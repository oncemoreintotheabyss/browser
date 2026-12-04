/// A host source: an optional scheme, a host pattern, an optional port, and an optional path,
/// as in `https://*.example.com:443/path/`.
///
/// https://w3c.github.io/webappsec-csp/#grammardef-host-source
public struct CSPHostSource: Sendable, Hashable {
  /// The scheme before `://`, as written.
  public var scheme: String?
  /// `*`, a host such as `example.com`, or a wildcard such as `*.example.com`, as written.
  public var host: String
  /// Digits or `*`.
  public var port: String?
  /// Empty, or a path starting with `/`.
  public var path: String

  public init(scheme: String? = nil, host: String, port: String? = nil, path: String = "") {
    self.scheme = scheme
    self.host = host
    self.port = port
    self.path = path
  }
}
