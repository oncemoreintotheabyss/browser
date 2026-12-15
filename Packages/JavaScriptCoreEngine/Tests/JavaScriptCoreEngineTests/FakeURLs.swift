import Foundation
import ScriptEngineInterface

/// A stand-in for the page's URL parser, enough to test the bindings: Foundation's resolution
/// of `input` against `base`, which must give a scheme and a host, and `URLComponents` for the
/// setters, which set a component as given. The URL Standard's own parser is tested where the
/// pages run through these bindings.
struct FakeURLs: URLParsing {
  func parse(_ input: String, base: String?) -> ParsedURL? {
    let baseURL = base.flatMap { URL(string: $0) }
    guard let url = URL(string: input, relativeTo: baseURL)?.absoluteURL,
      let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
    else { return nil }
    return Self.parsed(components)
  }

  func setting(_ attribute: URLAttribute, to value: String, on href: String) -> ParsedURL? {
    guard var components = URLComponents(string: href) else { return nil }
    switch attribute {
    case .hash: components.fragment = Self.dropping("#", from: value)
    case .host, .hostname: components.host = value
    case .password: components.password = value.isEmpty ? nil : value
    case .pathname: components.path = value
    case .port: components.port = Int(value)
    case .protocol: components.scheme = Self.dropping(":", from: value)
    case .search: components.query = Self.dropping("?", from: value)
    case .username: components.user = value.isEmpty ? nil : value
    }
    return Self.parsed(components)
  }

  private static func dropping(_ prefix: String, from value: String) -> String? {
    let rest = value.hasPrefix(prefix) ? String(value.dropFirst(prefix.count)) : value
    return rest.isEmpty ? nil : rest
  }

  private static func parsed(_ components: URLComponents) -> ParsedURL? {
    guard let href = components.string, let scheme = components.scheme,
      let hostname = components.host, !hostname.isEmpty
    else { return nil }
    let port = components.port.map(String.init) ?? ""
    let host = port.isEmpty ? hostname : "\(hostname):\(port)"
    return ParsedURL(
      href: href, origin: "\(scheme)://\(host)", protocol: "\(scheme):",
      username: components.user ?? "", password: components.password ?? "", host: host,
      hostname: hostname, port: port, pathname: components.path,
      search: components.query.map { "?\($0)" } ?? "",
      hash: components.fragment.map { "#\($0)" } ?? "")
  }
}
