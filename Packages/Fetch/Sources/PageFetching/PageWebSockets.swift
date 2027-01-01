public import DOM
public import Fetch
public import ScriptEngineInterface

/// A document's `WebSocket` connections, through the engine's `Fetcher`: its checks of the
/// document's policies, and its `Origin` and cookies, are those of any request the document
/// makes.
@MainActor
public final class PageWebSockets: WebSocketConnecting {
  private let fetcher: Fetcher
  private let client: RequestClient

  /// The connections that are open, or opening.
  private var sockets: [ObjectIdentifier: PageWebSocket] = [:]

  /// Connections through `fetcher` for the document whose requests have `client`.
  public init(fetcher: Fetcher, client: RequestClient) {
    self.fetcher = fetcher
    self.client = client
  }

  public func connect(
    _ request: WebSocketRequest, document: NodeID, in tree: DOMTree,
    client listener: any WebSocketClient
  ) -> any WebSocketConnection {
    let socket = PageWebSocket(listener: listener)
    sockets[ObjectIdentifier(socket)] = socket
    socket.open(request, through: fetcher, client: client) { [weak self] in
      self?.sockets[ObjectIdentifier(socket)] = nil
    }
    return socket
  }

  /// Closes every connection of a document that is going away, as 1001 says, and tells its
  /// scripts nothing more.
  ///
  /// https://websockets.spec.whatwg.org/#make-disappear
  public func closeAll() {
    for socket in sockets.values { socket.goAway() }
    sockets = [:]
  }
}
