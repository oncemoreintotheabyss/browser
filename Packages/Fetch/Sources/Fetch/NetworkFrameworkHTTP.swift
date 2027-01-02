import Network

/// The real `HTTPNetwork`: HTTP/1.1 and HTTP/2 over Network.framework connections, TCP for
/// `http` and TLS for `https`, with HTTP/2 when an `https` server chooses `h2` by ALPN. It
/// never follows redirects, keeps no cookies, and has no cache; Fetch does what the standard
/// says about each. App Transport Security applies to `URLSession`, not to
/// Network.framework, so plain `http` works in a sandboxed app.
///
/// Persistent connections are kept and reused per scheme, host, and port, and HTTP/2
/// connections are shared by every request to their endpoint; copies of one value share them.
public struct NetworkFrameworkHTTP: HTTPNetwork {
  /// How long to wait for a connection, and for each piece of a response.
  public var timeout: Duration

  /// Which proxies connections go through; nil reads the system's settings for each request,
  /// so a change in System Settings applies without a relaunch.
  public var proxySettings: ProxySettings?

  private let autoConfigurationScripts = ProxyAutoConfigurationScripts()

  private let pool = HTTP1ConnectionPool()
  /// Whether HTTP/3 is tried where a server offers it (`Alt-Svc`).
  public var isHTTP3Enabled: Bool

  private let sessions = HTTP2Sessions()
  private let http3Sessions = HTTP3Sessions()
  private let altServices = AltServices()
  private let proxyAuthentication: ProxyAuthentication?

  /// What is asked when a forward proxy answers 407; nil when nothing is.
  public var proxyCredentials: (any ProxyCredentialProvider)? { proxyAuthentication?.provider }

  /// - Parameter proxyCredentials: Asked when a forward proxy answers 407, and told when what
  ///   it gave works; nil passes the 407 on as the response.
  public init(
    timeout: Duration = .seconds(60), proxySettings: ProxySettings? = nil,
    isHTTP3Enabled: Bool = true, proxyCredentials: (any ProxyCredentialProvider)? = nil
  ) {
    self.timeout = timeout
    self.proxySettings = proxySettings
    self.isHTTP3Enabled = isHTTP3Enabled
    proxyAuthentication = proxyCredentials.map(ProxyAuthentication.init(provider:))
  }

  /// wptserve's host names and certificate authority; only tests can set it.
  private var testServer: TestServerAccess?

  /// A network for tests that reaches wptserve by its host names, with no proxies and no
  /// HTTP/3.
  package init(timeout: Duration, testServer: TestServerAccess) {
    self.init(timeout: timeout, proxySettings: ProxySettings.none, isHTTP3Enabled: false)
    self.testServer = testServer
  }

  public func send(_ request: Request) async throws -> Response {
    let settings = await autoConfigurationScripts.resolve(proxySettings ?? .system)
    let connector = NetworkFrameworkConnector(
      timeout: timeout, proxySettings: settings, testServer: testServer)
    // QUIC goes direct: an HTTP proxy cannot carry it.
    let isDirect =
      (try? HTTP1Endpoint(url: request.currentURL)).map { connector.route(for: $0) == .direct }
      ?? false
    let quic = NetworkFrameworkQUICConnector(timeout: min(timeout, .seconds(10)))
    let client = HTTPClient(
      http1: HTTP1Client(
        connector: connector, pool: pool, proxyAuthentication: proxyAuthentication),
      alpnConnector: connector,
      sessions: sessions,
      http3: isHTTP3Enabled && isDirect
        ? HTTP3Route(connector: quic, sessions: http3Sessions, altServices: altServices) : nil
    )
    return try await client.send(request)
  }

  /// Opens a `WebSocketChannel` along the route a request to the same server would take, so
  /// that no connection goes around a proxy.
  public func openWebSocket(_ request: Request) async throws -> Response {
    let settings = await autoConfigurationScripts.resolve(proxySettings ?? .system)
    let route = settings.route(for: try HTTP1Endpoint(url: request.currentURL))
    return try await Fetcher.obtainWebSocketConnection(
      request, route: route, testServer: testServer)
  }
}

/// Opens Network.framework connections: without ALPN for the HTTP/1.1 pool, and offering `h2`
/// then `http/1.1` to learn what an `https` server speaks.
struct NetworkFrameworkConnector: HTTP1Connector, ALPNConnector {
  var timeout: Duration
  /// nil for the system's settings, read for each connection.
  var proxySettings: ProxySettings?
  /// wptserve's host names and certificate authority, in tests.
  var testServer: TestServerAccess?

  func route(for endpoint: HTTP1Endpoint) -> ProxyRoute {
    (proxySettings ?? .system).route(for: endpoint)
  }

  func connect(to endpoint: HTTP1Endpoint) async throws(NetworkError) -> any HTTP1Transport {
    try await NetworkFrameworkTransport.connect(
      to: endpoint, timeout: timeout, route: route(for: endpoint), testServer: testServer)
  }

  func connect(offeringHTTP2To endpoint: HTTP1Endpoint) async throws(NetworkError)
    -> NegotiatedTransport
  {
    let transport = try await NetworkFrameworkTransport.connect(
      to: endpoint, timeout: timeout, applicationProtocols: ["h2", "http/1.1"],
      route: route(for: endpoint), testServer: testServer)
    return NegotiatedTransport(transport: transport, isHTTP2: transport.negotiatedProtocol == "h2")
  }
}

/// Network.framework's errors as `NetworkError` kinds.
enum NetworkErrorMapping {
  static func map(_ error: NWError) -> NetworkError {
    let message = error.localizedDescription
    switch error {
    case .dns: return NetworkError(.cannotFindHost, message)
    case .tls: return NetworkError(.secureConnectionFailed, message)
    case .posix(let code): return NetworkError(kind(of: code), message)
    default: return NetworkError(.other, message)
    }
  }

  static func kind(of code: POSIXErrorCode) -> NetworkError.Kind {
    switch code {
    case .ECONNREFUSED, .EHOSTDOWN: .cannotConnect
    case .ETIMEDOUT: .timedOut
    case .ENETDOWN, .ENETUNREACH, .EHOSTUNREACH: .notConnectedToInternet
    case .ECONNRESET, .ECONNABORTED, .EPIPE, .ENOTCONN: .connectionLost
    case .ECANCELED: .cancelled
    default: .other
    }
  }
}
