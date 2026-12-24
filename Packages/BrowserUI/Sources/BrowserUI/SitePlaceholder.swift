import Foundation
import Network

/// What stands in for a site's icon while it has none: the first character
/// of its domain, or a symbol for the kind of address when it is directly of
/// a file or has no domain.
enum SitePlaceholder: Equatable {
  /// An emoji, drawn as it is.
  case emoji(String)

  /// A letter that has no SF Symbol, to draw in a square like the ones that
  /// do.
  case letter(String)

  /// An SF Symbol, by name.
  case symbol(String)

  /// - Parameters:
  ///   - url: The page's address, or `nil` for a blank tab.
  ///   - hasFailed: Whether the page failed to load, which leaves no address
  ///     to show.
  init(url: URL?, hasFailed: Bool = false) {
    self = hasFailed ? .symbol("square.slash") : Self.placeholder(for: url)
  }

  private static func placeholder(for url: URL?) -> Self {
    guard let url, let scheme = url.scheme?.lowercased(), scheme != "about" else {
      return .symbol("square.dashed")
    }
    guard scheme != "data" else { return .symbol("app.grid.2x2") }
    if let fileSymbol = FileSymbol(url: url).name { return .symbol(fileSymbol) }
    guard !url.isFileURL else { return .symbol("document.fill") }
    guard let host = url.host()?.lowercased() else { return .symbol("globe") }
    guard host != "localhost" else { return .symbol("house.fill") }
    guard IPv6Address(host) == nil else { return .symbol("network") }
    guard IPv4Address(host) == nil else { return .symbol("globe") }

    // `URLComponents` gives an international domain in its own characters,
    // where `URL` may give its encoded form, which starts with `xn--`.
    let components = URLComponents(url: url, resolvingAgainstBaseURL: true)
    return placeholder(forDomain: components?.host?.lowercased() ?? host)
  }

  /// The placeholder for the first character of `domain`, not counting a
  /// leading `www.`.
  private static func placeholder(forDomain domain: String) -> Self {
    let site = domain.hasPrefix("www.") ? String(domain.dropFirst("www.".count)) : domain
    // Still encoded, so the letter it starts with is not its own.
    guard !site.hasPrefix("xn--"), let first = site.first else {
      return .symbol("questionmark.square.fill")
    }
    guard !first.isASCII else {
      let hasSymbol = first.isLetter || first.isNumber
      return .symbol(hasSymbol ? "\(first).square.fill" : "questionmark.square.fill")
    }
    guard let scalar = first.unicodeScalars.first, scalar.properties.isEmoji else {
      return .letter(first.uppercased())
    }

    // Asks for the color form of an emoji that is plain text by default.
    return .emoji(scalar.properties.isEmojiPresentation ? String(first) : "\(first)\u{FE0F}")
  }
}
