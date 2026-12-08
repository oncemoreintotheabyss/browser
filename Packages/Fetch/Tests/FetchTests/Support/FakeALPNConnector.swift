import Synchronization

@testable import Fetch

/// Hands out the connections a test lines up, as if each server had chosen `h2` or not by
/// ALPN, and counts how many were asked for.
final class FakeALPNConnector: ALPNConnector {
  private let connections: Mutex<[NegotiatedTransport]>
  private let count = Mutex(0)

  init(_ connections: [NegotiatedTransport]) {
    self.connections = Mutex(connections)
  }

  var connectCount: Int { count.withLock { $0 } }

  func connect(offeringHTTP2To endpoint: HTTP1Endpoint) async throws(NetworkError)
    -> NegotiatedTransport
  {
    count.withLock { $0 += 1 }
    let next = connections.withLock { $0.isEmpty ? nil : $0.removeFirst() }
    guard let next else { throw NetworkError(.cannotConnect, "no more connections") }
    return next
  }
}
