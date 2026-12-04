import BrowserData

extension SearchProvider {
  /// A provider that is not the default, so tests show the one they pass in
  /// is the one that is used.
  static let example = SearchProvider(
    name: "Example",
    urlTemplate: "https://search.example/?q={searchTerms}"
  )
}
