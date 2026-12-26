import Synchronization

@testable import Fetch

/// The header fields of the last handshake a `WebSocketTestServer` was sent.
final class HandshakeLog: Sendable {
  private let headers = Mutex<[Header]>([])

  var lastHeaders: [Header] { headers.withLock { $0 } }

  func record(_ fields: [(name: String, value: String)]) {
    headers.withLock { $0 = fields.map { Header(name: $0.name, value: $0.value) } }
  }
}
