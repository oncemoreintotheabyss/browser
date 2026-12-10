import CFNetwork
import Foundation

/// Which proxies connections go through: the HTTP proxy for `http`, the HTTPS proxy (CONNECT)
/// for `https`, SOCKS for either when its own proxy is not set, and none for the hosts in the
/// exceptions, simple host names when they are excluded, and loopback. `system` reads the
/// settings the user chose in System Settings.
///
/// https://developer.apple.com/documentation/cfnetwork/cfnetworkcopysystemproxysettings()
public struct ProxySettings: Sendable, Hashable {
  public var http: ProxyServer?
  public var https: ProxyServer?
  public var socks: ProxyServer?
  /// Host names, `*.`-prefixed domains, and IPv4 prefixes such as `169.254/16`.
  public var exceptions: [String]
  /// Whether a host name without a dot goes direct.
  public var excludesSimpleHostnames: Bool
  /// A proxy auto-configuration script, asked before the proxies above. Where it gives no
  /// answer, they apply.
  public var autoConfiguration: ProxyAutoConfiguration?
  /// Where the auto-configuration script is, when it has not been fetched yet.
  public var autoConfigurationURL: URL?

  public init(
    http: ProxyServer? = nil,
    https: ProxyServer? = nil,
    socks: ProxyServer? = nil,
    exceptions: [String] = [],
    excludesSimpleHostnames: Bool = false
  ) {
    self.http = http
    self.https = https
    self.socks = socks
    self.exceptions = exceptions
    self.excludesSimpleHostnames = excludesSimpleHostnames
  }

  /// No proxies.
  public static let none = ProxySettings()

  /// The system's settings, as they are now.
  public static var system: ProxySettings {
    let settings = CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any]
    return ProxySettings(systemSettings: settings ?? [:])
  }

  /// Settings from a dictionary of `CFNetworkCopySystemProxySettings`'s keys.
  public init(systemSettings settings: [String: Any]) {
    self.init(
      http: Self.server(settings, "HTTP"),
      https: Self.server(settings, "HTTPS"),
      socks: Self.server(settings, "SOCKS"),
      exceptions: settings["ExceptionsList"] as? [String] ?? [],
      excludesSimpleHostnames: (settings["ExcludeSimpleHostnames"] as? Int ?? 0) != 0
    )
    if (settings["ProxyAutoConfigEnable"] as? Int ?? 0) != 0,
      let string = settings["ProxyAutoConfigURLString"] as? String
    {
      autoConfigurationURL = URL(string: string)
    }
  }

  private static func server(_ settings: [String: Any], _ prefix: String) -> ProxyServer? {
    guard (settings["\(prefix)Enable"] as? Int ?? 0) != 0,
      let host = settings["\(prefix)Proxy"] as? String, !host.isEmpty,
      let port = (settings["\(prefix)Port"] as? Int).flatMap(UInt16.init(exactly:))
    else { return nil }
    return ProxyServer(host: host, port: port)
  }

  /// The route for a connection to `endpoint`.
  func route(for endpoint: HTTP1Endpoint) -> ProxyRoute {
    let host = endpoint.host.serialized
    guard
      !ProxyExceptions.isDirect(
        host, exceptions: exceptions, excludesSimpleHostnames: excludesSimpleHostnames)
    else { return .direct }
    if let route = autoConfiguration?.route(for: endpoint) { return route }
    if endpoint.isSecure, let https { return .tunnel(https) }
    if !endpoint.isSecure, let http { return .forward(http) }
    if let socks { return .socks(socks) }
    return .direct
  }
}
