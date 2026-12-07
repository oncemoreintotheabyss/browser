/// A proxy's host and port.
public struct ProxyServer: Sendable, Hashable {
  public var host: String
  public var port: UInt16

  public init(host: String, port: UInt16) {
    self.host = host
    self.port = port
  }
}

/// How a connection reaches its endpoint: directly; through an HTTP proxy that forwards
/// `http` requests sent to it in absolute form (RFC 9112 section 3.2.2); tunnelled through an
/// HTTP proxy with CONNECT (RFC 9110 section 9.3.6); or through a SOCKS5 proxy (RFC 1928).
public enum ProxyRoute: Sendable, Hashable {
  case direct
  case forward(ProxyServer)
  case tunnel(ProxyServer)
  case socks(ProxyServer)
}
