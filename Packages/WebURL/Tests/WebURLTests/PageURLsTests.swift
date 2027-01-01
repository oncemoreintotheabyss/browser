import DocumentURLs
import ScriptEngineInterface
import Testing

/// What a page's `URL` class is told by this package's parser (`PageURLs`).
@Suite struct PageURLsTests {
  private let urls = PageURLs()

  @Test func aRelativeURLIsParsedAgainstItsBase() {
    let url = urls.parse("b?q#f", base: "https://example.test/a/")

    #expect(url?.href == "https://example.test/a/b?q#f")
    #expect(url?.search == "?q")
  }

  /// `new URL("https://example.test/", "not a URL")` throws, though the first is absolute.
  @Test func aBaseThatIsNoURLFails() {
    #expect(urls.parse("https://example.test/", base: "not a URL") == nil)
  }

  @Test func aSetterChangesTheURL() {
    let url = urls.setting(.port, to: "8080", on: "https://example.test/")
    #expect(url?.href == "https://example.test:8080/")
  }
}
