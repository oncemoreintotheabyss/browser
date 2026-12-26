/// The layer under "HTTP-network fetch": sends one HTTP request and hands back the response
/// it gets, without following redirects (Fetch does that), without a cache, and without
/// cookies. `NetworkFrameworkHTTP` is the real one; tests use a fake that serves fixture files.
///
/// https://fetch.spec.whatwg.org/#concept-http-network-fetch
public protocol HTTPNetwork: Sendable {
  /// Sends `request`'s method, current URL, header list, and body. Returns the response with
  /// its status, status message, header list, and body (a stream, typically). A redirect is a
  /// response like any other. Throws only when there is no response at all (a DNS, connection,
  /// or TLS failure), which fetch turns into a network error.
  func send(_ request: Request) async throws -> Response

  /// "Obtain a WebSocket connection" for a request in the WebSocket mode, and its opening
  /// handshake: a 101 response that carries the connection. By default, a `WebSocketChannel`
  /// over Network.framework to the request's current URL.
  ///
  /// https://websockets.spec.whatwg.org/#concept-websocket-connection-obtain
  func openWebSocket(_ request: Request) async throws -> Response
}

extension HTTPNetwork {
  public func openWebSocket(_ request: Request) async throws -> Response {
    try await Fetcher.obtainWebSocketConnection(request)
  }
}
