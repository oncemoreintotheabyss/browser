import BrowserData
import Foundation
import Testing

struct SearchProviderTests {
  let provider = SearchProvider(
    name: "Example",
    urlTemplate: "https://search.example/find?q={searchTerms}&source=browser"
  )

  @Test
  func `the search terms replace the placeholder in the template`() {
    let url = provider.searchURL(for: "swift")

    #expect(url?.absoluteString == "https://search.example/find?q=swift&source=browser")
  }

  @Test(arguments: [
    ("two words", "two%20words"),
    ("a&b=c", "a%26b%3Dc"),
    ("c++ #1?", "c%2B%2B%20%231%3F"),
    ("100%", "100%25"),
    ("café", "caf%C3%A9"),
    ("path/to", "path%2Fto"),
  ])
  func `characters with a meaning in a URL are percent-encoded`(terms: String, encoded: String) {
    let url = provider.searchURL(for: terms)

    #expect(url?.absoluteString == "https://search.example/find?q=\(encoded)&source=browser")
  }

  @Test
  func `a template with no placeholder has no search URL`() {
    let provider = SearchProvider(name: "Broken", urlTemplate: "https://search.example/")

    #expect(provider.searchURL(for: "swift") == nil)
  }

  @Test
  func `the default provider is DuckDuckGo's HTML search`() {
    let url = SearchProvider.duckDuckGo.searchURL(for: "swift language")

    #expect(SearchProvider.duckDuckGo.name == "DuckDuckGo")
    #expect(url?.absoluteString == "https://html.duckduckgo.com/html/?q=swift%20language")
  }

  @Test
  func `the built-in providers start with the default and each makes a search URL`() {
    let urls = SearchProvider.builtIn.map { $0.searchURL(for: "swift")?.absoluteString }

    #expect(SearchProvider.builtIn.first == .duckDuckGo)
    #expect(
      urls == [
        "https://html.duckduckgo.com/html/?q=swift",
        "https://www.bing.com/search?q=swift",
        "https://search.brave.com/search?q=swift",
      ]
    )
  }
}
