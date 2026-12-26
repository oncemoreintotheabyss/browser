/// What a `WebSocket` asks to connect to.
///
/// https://websockets.spec.whatwg.org/#dom-websocket-websocket
public struct WebSocketRequest: Equatable, Sendable {
  /// The `ws:` or `wss:` URL, serialized, with no fragment.
  public var url: String

  /// The subprotocols the script asked for, in its order: `Sec-WebSocket-Protocol`.
  public var protocols: [String]

  /// The document whose window made the request.
  public var client: ResourceClient?

  public init(url: String, protocols: [String] = [], client: ResourceClient? = nil) {
    self.url = url
    self.protocols = protocols
    self.client = client
  }
}
