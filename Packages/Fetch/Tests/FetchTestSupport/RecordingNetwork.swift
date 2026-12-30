import Synchronization

@testable import Fetch

/// A network that keeps every request `network` is sent, in order, so a test can see what
/// Fetch sent to a real server.
final class RecordingNetwork: HTTPNetwork {
  private let network: any HTTPNetwork
  private let sent = Mutex<[Request]>([])

  var requests: [Request] { sent.withLock { $0 } }

  init(_ network: any HTTPNetwork) {
    self.network = network
  }

  func send(_ request: Request) async throws -> Response {
    sent.withLock { $0.append(request) }
    return try await network.send(request)
  }

  func openWebSocket(_ request: Request) async throws -> Response {
    sent.withLock { $0.append(request) }
    return try await network.openWebSocket(request)
  }
}
