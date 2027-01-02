import DOM
import ScriptEngineInterface

/// WebSocket connections that fail before `connect` returns, as a caller's policies make them.
@MainActor
final class FailingWebSockets: WebSocketConnecting {
  private(set) var urls: [String] = []

  func connect(
    _ request: WebSocketRequest, document: NodeID, in tree: DOMTree,
    client: any WebSocketClient
  ) -> any WebSocketConnection {
    urls.append(request.url)
    client.failed()
    client.closed(code: 1006, reason: "", wasClean: false)
    return ClosedConnection()
  }
}

/// A connection with nothing to send on or close.
@MainActor
private final class ClosedConnection: WebSocketConnection {
  func send(_ message: WebSocketMessage) {}

  func close(code: Int?, reason: String) {}
}
