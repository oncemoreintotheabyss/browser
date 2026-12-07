import Synchronization

/// Where HTTP/3 may be tried: for each `https` endpoint, the port of an `h3` alternative its
/// responses offered (on the same host) and until when, and the endpoints where QUIC failed
/// lately, which are left alone for a while (RFC 7838 section 2.4). Kept in memory, with a clock
/// passed in.
///
/// https://www.rfc-editor.org/rfc/rfc7838
final class AltServices: Sendable {
  /// How long an endpoint whose QUIC connection failed is not tried again.
  static let brokenTime: Duration = .seconds(300)

  private struct State {
    var http3: [HTTP1Endpoint: (port: UInt16, until: Duration)] = [:]
    var broken: [HTTP1Endpoint: Duration] = [:]
  }

  private let state = Mutex(State())
  private let uptime: @Sendable () -> Duration

  init(uptime: (@Sendable () -> Duration)? = nil) {
    if let uptime {
      self.uptime = uptime
    } else {
      let start = ContinuousClock.now
      self.uptime = { ContinuousClock.now - start }
    }
  }

  /// The port to try HTTP/3 on, if the endpoint offered it and has not failed lately.
  func http3Port(for endpoint: HTTP1Endpoint) -> UInt16? {
    let now = uptime()
    return state.withLock { state in
      if let until = state.broken[endpoint], until > now { return nil }
      guard let offer = state.http3[endpoint], offer.until > now else { return nil }
      return offer.port
    }
  }

  /// Records what a response\x27s `Alt-Svc` value offers: the first same-host `h3` alternative,
  /// or none after `clear`.
  func record(_ value: String?, for endpoint: HTTP1Endpoint) {
    guard endpoint.isSecure, let value else { return }
    let now = uptime()
    state.withLock { state in
      guard let alternatives = AltService.parse(value) else {
        state.http3[endpoint] = nil
        return
      }
      let ownHost = endpoint.host.serialized
      if let offer = alternatives.first(where: {
        $0.protocolID == "h3" && ($0.host == nil || $0.host == ownHost)
      }) {
        state.http3[endpoint] = (offer.port, now + .seconds(offer.maxAge))
      }
    }
  }

  /// QUIC to the endpoint failed: leave it alone for a while.
  func markBroken(_ endpoint: HTTP1Endpoint) {
    let now = uptime()
    state.withLock { $0.broken[endpoint] = now + Self.brokenTime }
  }
}
