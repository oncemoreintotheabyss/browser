import Synchronization

@testable import Fetch

/// Hands out the QUIC sessions a test lines up, each with the server's control stream open;
/// with none left, connecting fails, as a network that blocks UDP does.
final class FakeQUICConnector: QUICConnector {
  private let sessions: Mutex<[HTTP3TestSession]>
  private let count = Mutex(0)

  init(_ sessions: [HTTP3TestSession]) {
    self.sessions = Mutex(sessions)
  }

  var connectCount: Int { count.withLock { $0 } }

  func connect(to endpoint: HTTP1Endpoint, port: UInt16) async throws(NetworkError)
    -> any HTTP3Session
  {
    count.withLock { $0 += 1 }
    guard let session = sessions.withLock({ $0.isEmpty ? nil : $0.removeFirst() }) else {
      throw NetworkError(.cannotConnect, "QUIC did not connect")
    }
    session.openServerStream(HTTP3TestSession.controlStream)
    return session
  }
}
