/// A WebSocket message: text, or binary data.
///
/// https://websockets.spec.whatwg.org/#feedback-from-the-protocol
public enum WebSocketMessage: Sendable, Hashable {
  case text(String)
  case binary([UInt8])
}
