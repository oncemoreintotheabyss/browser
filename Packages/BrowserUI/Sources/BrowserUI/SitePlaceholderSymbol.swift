import Foundation

/// The symbol that stands in for a site's icon while it has none: the first
/// letter or digit of its domain in a square, or a globe when there is none.
struct SitePlaceholderSymbol {
  let url: URL?

  /// The name of the SF Symbol.
  var name: String {
    guard let character = firstCharacter else { return "globe" }

    return "\(character).square.fill"
  }

  /// The domain's first character, without a leading `www.`, when there is
  /// a symbol for it.
  private var firstCharacter: Character? {
    guard let host = url?.host()?.lowercased() else { return nil }

    let domain = host.hasPrefix("www.") ? String(host.dropFirst("www.".count)) : host
    // An encoded international domain, whose first letter is not its own.
    guard !domain.hasPrefix("xn--"), let first = domain.first else { return nil }
    guard first.isASCII, first.isLetter || first.isNumber else { return nil }

    return first
  }
}
