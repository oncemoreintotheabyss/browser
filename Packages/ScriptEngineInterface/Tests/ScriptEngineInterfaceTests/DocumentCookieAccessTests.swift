import DOM
import DocumentParser
import ScriptEngineInterface
import Testing

/// Cookies kept as one cookie string per URL, as the tests below need no more.
@MainActor
private final class CookieStringsByURL: DocumentCookieAccess {
  var cookieStrings: [String: String] = [:]

  func cookieString(for url: String, origins: [DocumentOrigin]) -> String {
    cookieStrings[url] ?? ""
  }

  func receive(cookieString: String, for url: String, origins: [DocumentOrigin]) {
    cookieStrings[url] = cookieString
  }
}

/// Selectors that never parse: these tests do not match anything.
private struct NoSelectors: SelectorParsing {
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector {
    throw .syntax
  }
}

/// Computed style with no properties.
private struct NoComputedStyle: ComputedStyleReading {
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String {
    ""
  }
}

@MainActor
@Suite struct DocumentCookieAccessTests {
  @Test func aHostHasDocumentCookiesOnlyWhenThePageGivesThem() {
    let without = DocumentHost(selectors: NoSelectors(), computedStyle: NoComputedStyle())
    let with = DocumentHost(
      selectors: NoSelectors(), computedStyle: NoComputedStyle(),
      documentCookies: CookieStringsByURL())

    #expect(without.documentCookies == nil)
    #expect(with.documentCookies != nil)
  }

  @Test func aReceivedCookieStringIsReadBackForItsURL() {
    let cookies = CookieStringsByURL()

    let origins = [DocumentOrigin.tuple("https://example.com")]

    cookies.receive(cookieString: "a=1", for: "https://example.com/", origins: origins)

    #expect(cookies.cookieString(for: "https://example.com/", origins: origins) == "a=1")
  }
}
