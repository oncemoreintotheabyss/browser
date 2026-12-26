/// A WebSocket message's data: text from a text frame, bytes from a binary one.
/// https://websockets.spec.whatwg.org/#feedback-from-the-protocol
public enum WebSocketPayload: Sendable, Equatable {
  case text(String)
  case binary([UInt8])
}
