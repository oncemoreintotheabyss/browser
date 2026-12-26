/// What a WebSocket connection hands its reader next: a message, or the connection's close.
/// A close without a status code has code 1005, and one without a closing handshake 1006,
/// as RFC 6455 section 7.1.5 says.
public enum WebSocketChannelEvent: Sendable, Equatable {
  case message(WebSocketPayload)
  case closed(code: Int, reason: String, wasClean: Bool)
}
