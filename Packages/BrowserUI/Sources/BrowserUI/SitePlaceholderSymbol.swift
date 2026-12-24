import Foundation
import Network

/// The symbol that stands in for a site's icon while it has none: the first
/// letter or digit of its domain in a square, or a symbol for the kind of
/// address when it has no domain to take one from.
struct SitePlaceholderSymbol {
  let url: URL?

  /// Whether the page failed to load, which leaves no address to show.
  var hasFailed = false

  /// The name of the SF Symbol.
  var name: String {
    guard !hasFailed else { return "square.slash" }
    guard let url, let scheme = url.scheme?.lowercased(), scheme != "about" else {
      return "square.dashed"
    }
    guard scheme != "data" else { return "app.grid.2x2" }
    guard !url.isFileURL else { return "document.fill" }
    guard let host = url.host()?.lowercased() else { return "globe" }
    guard host != "localhost" else { return "house.fill" }
    guard IPv6Address(host) == nil else { return "network" }
    guard IPv4Address(host) == nil else { return "globe" }

    return Self.name(forDomain: host)
  }

  /// The symbol for the first character of `domain`, not counting a leading
  /// `www.`.
  private static func name(forDomain domain: String) -> String {
    let site = domain.hasPrefix("www.") ? String(domain.dropFirst("www.".count)) : domain
    // An international domain has no symbol for its first letter, and when it
    // is encoded the letter it starts with is not its own.
    guard !site.hasPrefix("xn--"), let first = site.first, first.isASCII,
      first.isLetter || first.isNumber
    else { return "questionmark.square.fill" }

    return "\(first).square.fill"
  }
}
