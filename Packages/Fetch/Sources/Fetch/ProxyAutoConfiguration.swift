import CFNetwork
import Foundation

/// A proxy auto-configuration (PAC) script: JavaScript whose `FindProxyForURL(url, host)`
/// answers which proxy a URL goes through. CFNetwork runs it; the first answer it gives that
/// this client can use is the route. The script sees only the scheme, host, and port, never the
/// path or query, as browsers hand it for `https`.
///
/// https://developer.apple.com/documentation/cfnetwork/cfnetworkcopyproxiesforautoconfigurationscript(_:_:_:)
public struct ProxyAutoConfiguration: Sendable, Hashable {
  public var script: String

  public init(script: String) {
    self.script = script
  }

  /// The route for a connection to `endpoint`, or `nil` when the script does not run or gives
  /// no answer this client can use.
  func route(for endpoint: HTTP1Endpoint) -> ProxyRoute? {
    let scheme = endpoint.isSecure ? "https" : "http"
    guard
      let url = URL(string: "\(scheme)://\(endpoint.host.serialized):\(endpoint.port)/"),
      let answers = proxies(for: url)
    else { return nil }
    return answers.lazy.compactMap { Self.route($0, isSecure: endpoint.isSecure) }.first
  }

  private func proxies(for url: URL) -> [[String: Any]]? {
    var error: Unmanaged<CFError>?
    let answers = CFNetworkCopyProxiesForAutoConfigurationScript(
      script as CFString, url as CFURL, &error)
    error?.release()
    return answers?.takeRetainedValue() as? [[String: Any]]
  }

  private static func route(_ answer: [String: Any], isSecure: Bool) -> ProxyRoute? {
    let type = answer[kCFProxyTypeKey as String] as? String
    if type == kCFProxyTypeNone as String { return .direct }
    guard
      let host = answer[kCFProxyHostNameKey as String] as? String, !host.isEmpty,
      let port = (answer[kCFProxyPortNumberKey as String] as? Int).flatMap(UInt16.init(exactly:))
    else { return nil }
    let server = ProxyServer(host: host, port: port)
    let httpTypes = [kCFProxyTypeHTTP as String, kCFProxyTypeHTTPS as String]
    if let type, httpTypes.contains(type) { return isSecure ? .tunnel(server) : .forward(server) }
    if type == kCFProxyTypeSOCKS as String { return .socks(server) }
    return nil
  }
}
