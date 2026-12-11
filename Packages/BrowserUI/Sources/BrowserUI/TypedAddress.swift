import Foundation

/// Text a person typed into the address bar, and what it means: an address
/// to load, or else terms to search the web for.
struct TypedAddress {
  /// Schemes that are written without `//` and so cannot be told apart from
  /// a `host:port` pair by their shape.
  private static let schemesWithoutAuthority: Set<String> = ["about", "data"]

  /// Schemes whose URLs are meaningless without a host.
  private static let schemesNeedingHost: Set<String> = ["http", "https"]

  let text: String

  /// The URL to load, or `nil` when the text is not an address.
  ///
  /// Text with a scheme is used as written. Text without one is an address
  /// only when it starts with something shaped like a host: it has a dot or
  /// a port, or is `localhost`. That is then loaded over HTTPS. An absolute
  /// path, such as one dropped from the Finder, is a file.
  var url: URL? {
    if trimmed.hasPrefix("/") {
      return URL(filePath: trimmed)
    }
    guard !trimmed.isEmpty, !trimmed.contains(where: \.isWhitespace) else { return nil }

    let hasScheme = hasScheme
    let withScheme = hasScheme ? trimmed : "https://\(trimmed)"
    guard let url = URL(string: withScheme), let scheme = url.scheme?.lowercased() else {
      return nil
    }

    let hasHost = url.host()?.isEmpty == false
    guard hasHost || !Self.schemesNeedingHost.contains(scheme) else { return nil }
    guard hasScheme || isShapedLikeHost(url) else { return nil }

    return url
  }

  /// What to search the web for, or `nil` when the text is an address or
  /// there is no text.
  var searchTerms: String? {
    guard !trimmed.isEmpty, url == nil else { return nil }

    return trimmed
  }

  private var trimmed: String {
    text.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private var hasScheme: Bool {
    guard let scheme = URLComponents(string: trimmed)?.scheme?.lowercased() else { return false }

    return trimmed.contains("://") || Self.schemesWithoutAuthority.contains(scheme)
  }

  /// Whether a URL made by putting `https://` in front of the text has a
  /// host a person would have typed as an address, rather than a single word.
  private func isShapedLikeHost(_ url: URL) -> Bool {
    guard let host = url.host()?.lowercased() else { return false }

    return host.contains(".") || host.contains(":") || host == "localhost" || url.port != nil
  }
}
