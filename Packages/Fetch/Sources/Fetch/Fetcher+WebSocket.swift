import Network
import WebURL

extension Fetcher {
  /// How long a WebSocket's opening handshake may take.
  static let webSocketHandshakeTimeout = Duration.seconds(30)

  /// "Establish a WebSocket connection": a request for `url` with its scheme made `http` or
  /// `https`, fetched with the WebSocket mode, so that main fetch's checks (bad ports, Content
  /// Security Policy, mixed content, HSTS) and its headers (`Origin`, cookies, `User-Agent`)
  /// are the same as for any request. HTTP-network fetch opens the connection, whose
  /// `Set-Cookie` headers are stored as any response's.
  /// A network error, or a response other than the connection, fails it.
  ///
  /// https://websockets.spec.whatwg.org/#concept-websocket-establish
  public func establishWebSocketConnection(
    url: WebURL, protocols: [String], client: RequestClient?
  ) async throws(NetworkError) -> WebSocketChannel {
    var httpURL = url
    httpURL.attributes.protocol = url.scheme == "wss" ? "https" : "http"
    var request = Request(url: httpURL)
    request.client = client
    request.serviceWorkersMode = .none
    request.referrer = .noReferrer
    request.mode = .webSocket
    request.credentialsMode = .include
    request.cacheMode = .noStore
    request.redirectMode = .error
    request.webSocketProtocols = protocols
    let response = await fetch(request)
    if let error = response.networkError { throw error }
    guard let channel = response.unfiltered.webSocketChannel else {
      throw NetworkError(.badServerResponse, "the server did not open a WebSocket connection")
    }
    return channel
  }

  /// "Obtain a WebSocket connection" and its opening handshake, for HTTP-network fetch:
  /// Network.framework adds the handshake's own header fields, `Sec-WebSocket-Protocol` from
  /// the request's protocols among them, and checks the server's answer. The connection goes
  /// along `route`. `testServer` is wptserve, in tests, which its own host names then reach.
  ///
  /// https://websockets.spec.whatwg.org/#concept-websocket-connection-obtain
  static func obtainWebSocketConnection(
    _ request: Request, route: ProxyRoute, testServer: TestServerAccess? = nil
  ) async throws(NetworkError) -> Response {
    var url = request.currentURL
    url.attributes.protocol = url.scheme == "https" ? "wss" : "ws"
    var headers = request.headerList
    let tls = NWProtocolTLS.Options()
    testServer?.route(&url, headers: &headers, tls: tls)
    let channel = try await WebSocketChannel.open(
      url: url, protocols: request.webSocketProtocols, headers: headers,
      timeout: webSocketHandshakeTimeout, route: route, tls: tls)
    var response = Response(status: 101, headerList: channel.responseHeaders)
    response.urlList = request.urlList
    response.webSocketChannel = channel
    return response
  }
}
