import Fetch
import Synchronization

/// A network that opens WebSocket connections and nothing else, counting those it is asked for.
final class WebSocketOnlyNetwork: HTTPNetwork {
  /// Opens them as the real network does.
  private struct Opener: HTTPNetwork {
    func send(_ request: Request) async throws -> Response {
      throw NetworkError(.cannotFindHost, "this network has only WebSockets")
    }
  }

  private let count = Mutex(0)

  var openCount: Int { count.withLock { $0 } }

  func send(_ request: Request) async throws -> Response {
    try await Opener().send(request)
  }

  func openWebSocket(_ request: Request) async throws -> Response {
    count.withLock { $0 += 1 }
    return try await Opener().openWebSocket(request)
  }
}
