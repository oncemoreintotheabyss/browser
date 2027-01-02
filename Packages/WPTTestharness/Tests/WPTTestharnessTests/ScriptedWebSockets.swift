import DOM
import ScriptEngineInterface

/// WebSocket connections that do only what a test has them do: each keeps its `WebSocket`, for
/// the test to tell what happens, and tells the test what its page sends and closes.
@MainActor
final class ScriptedWebSockets: WebSocketConnecting {
  private(set) var urls: [String] = []
  /// The `WebSocket` of the last connection that is not closed.
  private(set) var client: (any WebSocketClient)?

  /// Told of each connection before it is made.
  var onConnect: (@MainActor () -> Void)?
  var onSend: (@MainActor (WebSocketMessage) -> Void)?
  var onClose: (@MainActor (Int?, String) -> Void)?

  func connect(
    _ request: WebSocketRequest, document: NodeID, in tree: DOMTree,
    client: any WebSocketClient
  ) -> any WebSocketConnection {
    urls.append(request.url)
    self.client = client
    onConnect?()
    return ScriptedConnection(webSockets: self)
  }

  /// Opens the connection.
  func open() {
    client?.connectionEstablished(protocol: "", extensions: "")
  }

  /// Closes the connection.
  func close(code: Int, reason: String, wasClean: Bool) {
    client?.closed(code: code, reason: reason, wasClean: wasClean)
    client = nil
  }
}

/// A connection that tells its test what its page does.
@MainActor
private final class ScriptedConnection: WebSocketConnection {
  private let webSockets: ScriptedWebSockets

  init(webSockets: ScriptedWebSockets) {
    self.webSockets = webSockets
  }

  func send(_ message: WebSocketMessage) {
    webSockets.onSend?(message)
  }

  func close(code: Int?, reason: String) {
    webSockets.onClose?(code, reason)
  }
}
