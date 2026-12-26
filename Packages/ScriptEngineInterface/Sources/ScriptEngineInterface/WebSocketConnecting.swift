import DOM

/// Where a window realm's `WebSocket` objects connect: the page's network.
///
/// The engine runs the `WebSocket` constructor's steps and owns the object, its state, and its
/// events; the page establishes the connection (the fetch, its Content Security Policy checks,
/// and the opening handshake) and runs the protocol, telling the `client` what happens. The
/// engine queues a task for each event, so the page may call the client at any time, even
/// before `connect` returns.
///
/// https://websockets.spec.whatwg.org/#websocket-opening-handshake
@MainActor
public protocol WebSocketConnecting: AnyObject {
  /// Establish a WebSocket connection for `request`, made by the window of `document` in
  /// `tree`, whose Content Security Policy the connection's fetch is checked against.
  func connect(
    _ request: WebSocketRequest, document: NodeID, in tree: DOMTree,
    client: any WebSocketClient
  ) -> any WebSocketConnection
}
