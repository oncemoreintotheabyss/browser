/// What a WebSocket connection tells the `WebSocket` it belongs to.
///
/// https://websockets.spec.whatwg.org/#feedback-from-the-protocol
@MainActor
public protocol WebSocketClient: AnyObject {
  /// The WebSocket connection is established, with the subprotocol and extensions in use.
  func connectionEstablished(protocol: String, extensions: String)

  /// A WebSocket message has been received.
  func received(_ message: WebSocketMessage)

  /// Fail the WebSocket connection: it could not be established, or the protocol failed.
  /// The connection is closed after, with `closed`.
  func failed()

  /// The WebSocket connection is closed: its close code (1005 when the close frame had none,
  /// 1006 when no close frame came), its reason, and whether the closing handshake completed.
  func closed(code: Int, reason: String, wasClean: Bool)

  /// Content Security Policy violations the connection's fetch found, which the engine
  /// reports at the document.
  func report(_ violations: [SecurityPolicyViolation])
}
