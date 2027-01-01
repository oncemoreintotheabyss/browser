public import ScriptEngineInterface
import WebURL

/// This package's parser and the `URL` interface's setters, as a page's `URL`, `Request`, and
/// `location` ask for them through `ScriptEngineInterface`'s seam.
public struct PageURLs: URLParsing {
  public init() {}

  public func parse(_ input: String, base: String?) -> ParsedURL? {
    var baseURL: WebURL?
    if let base {
      guard let parsedBase = WebURL(base) else { return nil }
      baseURL = parsedBase
    }
    return WebURL(input, base: baseURL).map(Self.parsed)
  }

  public func setting(_ attribute: URLAttribute, to value: String, on href: String) -> ParsedURL? {
    guard var url = WebURL(href) else { return nil }
    switch attribute {
    case .hash: url.attributes.hash = value
    case .host: url.attributes.host = value
    case .hostname: url.attributes.hostname = value
    case .password: url.attributes.password = value
    case .pathname: url.attributes.pathname = value
    case .port: url.attributes.port = value
    case .protocol: url.attributes.protocol = value
    case .search: url.attributes.search = value
    case .username: url.attributes.username = value
    }
    return Self.parsed(url)
  }

  private static func parsed(_ url: WebURL) -> ParsedURL {
    let attributes = url.attributes
    return ParsedURL(
      href: attributes.href, origin: attributes.origin, protocol: attributes.protocol,
      username: attributes.username, password: attributes.password, host: attributes.host,
      hostname: attributes.hostname, port: attributes.port, pathname: attributes.pathname,
      search: attributes.search, hash: attributes.hash)
  }
}
