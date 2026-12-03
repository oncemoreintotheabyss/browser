import Foundation

/// Text a person typed into the address bar, and the URL it means.
struct TypedAddress {
  /// Schemes that are written without `//` and so cannot be told apart from
  /// a `host:port` pair by their shape.
  private static let schemesWithoutAuthority: Set<String> = ["about", "data"]

  /// Schemes whose URLs are meaningless without a host.
  private static let schemesNeedingHost: Set<String> = ["http", "https"]

  let text: String

  /// The URL to load, or `nil` when the text is not an address.
  ///
  /// Text with a scheme is used as written. Anything else is taken to be a
  /// host, with an optional port and path, and loaded over HTTPS.
  var url: URL? {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty, !trimmed.contains(where: \.isWhitespace) else { return nil }

    let withScheme = hasScheme(trimmed) ? trimmed : "https://\(trimmed)"
    guard let url = URL(string: withScheme), let scheme = url.scheme?.lowercased() else {
      return nil
    }

    let hasHost = url.host()?.isEmpty == false
    guard hasHost || !Self.schemesNeedingHost.contains(scheme) else { return nil }

    return url
  }

  private func hasScheme(_ trimmed: String) -> Bool {
    guard let scheme = URLComponents(string: trimmed)?.scheme?.lowercased() else { return false }

    return trimmed.contains("://") || Self.schemesWithoutAuthority.contains(scheme)
  }
}
