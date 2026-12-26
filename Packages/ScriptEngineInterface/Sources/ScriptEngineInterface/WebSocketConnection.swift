/// An established, or establishing, WebSocket connection, which the `WebSocket` sends on and
/// closes.
///
/// https://websockets.spec.whatwg.org/#dom-websocket-send
@MainActor
public protocol WebSocketConnection: AnyObject {
  /// Sends a message, once the connection is established.
  func send(_ message: WebSocketMessage)

  /// Start the WebSocket closing handshake, with a close code and reason when given; before
  /// the connection is established, fail it instead.
  func close(code: Int?, reason: String)
}
