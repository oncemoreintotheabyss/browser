@testable import Fetch

/// Sends a test page's request again when its connection to wptserve was never made.
///
/// Under load, wptserve's single accepting thread and macOS's listen backlog of 128 stall
/// every new connection for seconds at a time, and a page whose requests share the
/// connection that stalls (an `.h2.` page's, all on one) loses all its subtests at once
/// (#1886). Nothing reached the server then, so any method is safe to send again. A failure
/// after the connection was made is the page's to see.
struct WPTResendingNetwork: HTTPNetwork {
  let network: any HTTPNetwork

  /// How many times a request goes out again before its failure stands.
  var resends = 2

  func send(_ request: Request) async throws -> Response {
    var attempt = 0
    while true {
      do {
        return try await network.send(request)
      } catch let error as NetworkError where Self.neverConnected(error) && attempt < resends {
        attempt += 1
      }
    }
  }

  /// Whether `error` is a connection that was refused or not made in time: the transport's
  /// "no connection within N seconds".
  static func neverConnected(_ error: NetworkError) -> Bool {
    switch error.kind {
    case .cannotConnect: true
    case .timedOut: error.message.hasPrefix("no connection")
    default: false
    }
  }
}
