public import Foundation

/// A web search the address bar can send text to: a name to show and a URL
/// with a place for the search terms.
///
/// This is a plain value so that it can become a setting: the app chooses one
/// and hands it to ``BrowserWindow``.
public struct SearchProvider: Equatable, Sendable {
  /// Where the search terms go in a ``urlTemplate``, as in OpenSearch.
  public static let searchTermsPlaceholder = "{searchTerms}"

  /// DuckDuckGo's HTML-only search page.
  public static let duckDuckGo = SearchProvider(
    name: "DuckDuckGo",
    urlTemplate: "https://html.duckduckgo.com/html/?q={searchTerms}"
  )

  /// The characters that mean nothing in any part of a URL (RFC 3986's
  /// unreserved set). Everything else in the search terms is percent-encoded.
  private static let unreservedCharacters = CharacterSet(
    charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
  )

  /// The provider's name as shown to the person choosing it.
  public let name: String

  /// The search URL, with ``searchTermsPlaceholder`` where the terms go.
  public let urlTemplate: String

  public init(name: String, urlTemplate: String) {
    self.name = name
    self.urlTemplate = urlTemplate
  }

  /// The URL that searches for the given terms, or `nil` when the template
  /// has no placeholder or does not make a URL.
  public func searchURL(for searchTerms: String) -> URL? {
    guard urlTemplate.contains(Self.searchTermsPlaceholder) else { return nil }
    guard
      let encodedTerms = searchTerms.addingPercentEncoding(
        withAllowedCharacters: Self.unreservedCharacters
      )
    else { return nil }

    let address = urlTemplate.replacingOccurrences(
      of: Self.searchTermsPlaceholder,
      with: encodedTerms
    )

    return URL(string: address)
  }
}
