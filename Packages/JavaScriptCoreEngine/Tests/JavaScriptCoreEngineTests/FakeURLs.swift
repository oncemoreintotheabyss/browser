import Foundation
import ScriptEngineInterface

/// A stand-in for the page's URL parser, enough to test the bindings: Foundation's resolution
/// of `input` against `base`, which must give a scheme and a host. The URL Standard's own
/// parser is tested where the pages run through these bindings.
struct FakeURLs: URLParsing {
  func parse(_ input: String, base: String?) -> ParsedURL? {
    let baseURL = base.flatMap { URL(string: $0) }
    guard let url = URL(string: input, relativeTo: baseURL)?.absoluteURL,
      let scheme = url.scheme, let host = url.host()
    else { return nil }
    let port = url.port.map { ":\($0)" } ?? ""
    return ParsedURL(
      href: url.absoluteString, origin: "\(scheme)://\(host)\(port)",
      includesCredentials: url.user() != nil || url.password() != nil)
  }
}
