import Network

extension ProxyRoute {
  /// The route for a connection that is not made of HTTP requests, as a WebSocket's: a proxy
  /// that forwards requests is asked for a tunnel.
  /// https://www.rfc-editor.org/rfc/rfc6455#section-4.1
  var tunneled: ProxyRoute {
    if case .forward(let proxy) = self { return .tunnel(proxy) }
    return self
  }

  /// Sends a connection with `parameters` through the route's CONNECT or SOCKS proxy. A direct
  /// connection needs nothing, and one to a forwarding proxy is made to the proxy itself.
  func configure(_ parameters: NWParameters) {
    guard let proxy = configuration else { return }
    let context = NWParameters.PrivacyContext(description: "Fetch proxy")
    context.proxyConfigurations = [proxy]
    parameters.setPrivacyContext(context)
  }

  private var configuration: ProxyConfiguration? {
    switch self {
    case .direct, .forward: return nil
    case .tunnel(let proxy):
      return ProxyConfiguration(
        httpCONNECTProxy: .hostPort(
          host: NWEndpoint.Host(proxy.host), port: NWEndpoint.Port(rawValue: proxy.port) ?? 80))
    case .socks(let proxy):
      return ProxyConfiguration(
        socksv5Proxy: .hostPort(
          host: NWEndpoint.Host(proxy.host), port: NWEndpoint.Port(rawValue: proxy.port) ?? 1080))
    }
  }
}
