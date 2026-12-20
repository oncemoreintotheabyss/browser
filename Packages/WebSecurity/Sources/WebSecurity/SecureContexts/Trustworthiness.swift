import Infra
import WebURL

/// Secure Contexts' "potentially trustworthy" origins and URLs, with the choices the spec leaves
/// to the user agent.
///
/// https://w3c.github.io/webappsec-secure-contexts/#algorithms
public struct Trustworthiness: Sendable, Hashable {
  /// Schemes the browser considers authenticated, such as its own packaged-app scheme (step 7).
  public var authenticatedSchemes: Set<String>
  /// Origins configured as trustworthy, for development, as ASCII serializations (step 8).
  public var trustworthyOrigins: Set<String>

  public init(authenticatedSchemes: Set<String> = [], trustworthyOrigins: Set<String> = []) {
    self.authenticatedSchemes = authenticatedSchemes
    self.trustworthyOrigins = trustworthyOrigins
  }

  /// No extra schemes or origins.
  public static let standard = Trustworthiness()

  /// Is the origin potentially trustworthy? `localhost` and `*.localhost` are, as the browser
  /// must resolve them to loopback (let-localhost-be-localhost).
  ///
  /// https://w3c.github.io/webappsec-secure-contexts/#is-origin-trustworthy
  public func isPotentiallyTrustworthy(_ origin: WebURL.Origin) -> Bool {
    guard case .tuple(let scheme, let host, _) = origin else { return false }

    if scheme == "https" || scheme == "wss" { return true }
    if Self.isLoopback(host) || Self.isLocalhost(host) { return true }
    if scheme == "file" || authenticatedSchemes.contains(scheme) { return true }
    return trustworthyOrigins.contains(origin.serialized)
  }

  /// Is the URL potentially trustworthy? `about:blank`, `about:srcdoc`, and `data:` URLs are,
  /// as they inherit their creator's context; so are `file:` URLs, whose origin `WebURL` makes
  /// opaque, which would otherwise end the origin check at its first step.
  ///
  /// https://w3c.github.io/webappsec-secure-contexts/#is-url-trustworthy
  public func isPotentiallyTrustworthy(_ url: WebURL) -> Bool {
    let serialized = url.serialized
    if serialized == "about:blank" || serialized == "about:srcdoc" { return true }
    if url.scheme == "data" || url.scheme == "file" { return true }
    return isPotentiallyTrustworthy(url.origin)
  }

  /// `127.0.0.0/8` or `::1/128`.
  static func isLoopback(_ host: WebURL.Host) -> Bool {
    switch host {
    case .ipv4(let address): address.value >> 24 == 127
    case .ipv6(let address): address.pieces == [0, 0, 0, 0, 0, 0, 0, 1]
    default: false
    }
  }

  /// `localhost`, `localhost.`, or a name ending in `.localhost` or `.localhost.`.
  static func isLocalhost(_ host: WebURL.Host) -> Bool {
    guard case .domain(let domain) = host else { return false }

    let name = ".".isCodeUnitSuffix(of: domain) ? String(domain.dropLast()) : domain
    return name == "localhost" || ".localhost".isCodeUnitSuffix(of: name)
  }
}
