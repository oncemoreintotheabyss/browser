import Fetch

/// Sends a test page's request again when its connection to wptserve failed before the
/// server could answer it.
///
/// Under load, wptserve's single accepting thread and macOS's listen backlog of 128 stall
/// every new connection for seconds at a time, and a page whose requests share the
/// connection that stalls (an `.h2.` page's, all on one) loses all its subtests at once
/// (#1886). A connection that was never made, or whose TLS handshake failed, reached no
/// server, so any method is safe to send again. A safe method (`GET`, `HEAD`) also goes out
/// again when its connection was lost or timed out some other way, since sending it twice
/// changes nothing on the server. A response that never came within the timeout is the
/// page's to see: pages wait on slow responses on purpose.
struct WPTResendingNetwork: HTTPNetwork {
  let network: any HTTPNetwork

  /// How many times a request goes out again before its failure stands.
  var resends = 2

  func send(_ request: Request) async throws -> Response {
    var attempt = 0
    while true {
      let start = ContinuousClock.now
      do {
        return try await network.send(request)
      } catch {
        let resending =
          (error as? NetworkError).map { Self.mayResend(request, after: $0) } == true
          && attempt < resends
        WPTNetworkLog.failure(
          error, sending: request, after: Self.seconds(since: start), resending: resending)
        guard resending else { throw error }
        attempt += 1
      }
    }
  }

  /// A WebSocket connection is opened once, as a failed one is the page's to see.
  func openWebSocket(_ request: Request) async throws -> Response {
    try await network.openWebSocket(request)
  }

  private static func seconds(since start: ContinuousClock.Instant) -> Double {
    let elapsed = ContinuousClock.now - start
    return Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
  }

  /// Whether `request` may go out again after `error`.
  static func mayResend(_ request: Request, after error: NetworkError) -> Bool {
    if neverConnected(error) { return true }
    guard request.method.isSafe else { return false }
    switch error.kind {
    case .connectionLost: return true
    case .timedOut: return !error.message.hasPrefix("no response")
    default: return false
    }
  }

  /// Whether `error` is a connection that was refused, not made in time (the transport's
  /// "no connection within N seconds"), or whose TLS handshake failed.
  static func neverConnected(_ error: NetworkError) -> Bool {
    switch error.kind {
    case .cannotConnect, .secureConnectionFailed: true
    case .timedOut: error.message.hasPrefix("no connection")
    default: false
    }
  }
}
