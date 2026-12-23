import ScriptEngineInterface
import Testing

/// A `link` element whose `rel` names a stylesheet fetches its `href` once it is connected and
/// enabled, and fires `load` or `error` for the answer (#2493).
@MainActor
@Suite struct StyleSheetLinkTests {
  @Test func aConnectedStyleSheetLinkFetchesItsHrefAsAStyle() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, url: "https://example.org/dir/page.html")
    try page.run("link-requests.js")

    let requests = fetcher.requests.map {
      [$0.url, $0.destination, $0.mode, $0.credentials, $0.integrity, $0.referrerPolicy]
        .joined(separator: " ")
    }
    #expect(
      requests == [
        "https://example.org/dir/plain.css style no-cors include  ",
        "https://example.org/dir/checked.css style cors same-origin sha256-abc no-referrer",
        "https://example.org/dir/disabled.css style no-cors include  ",
        "https://example.org/dir/later.css style no-cors include  ",
      ])
    #expect(
      page.messages == [
        "true stylesheet https://example.org/dir/later.css false false"
      ])
  }

  @Test func aStyleSheetLinkLoadsForAnOkCSSAnswerAndOtherwiseFiresError() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, mimeTypes: PageMIMETypes(),
      url: "https://example.org/dir/page.html")
    try page.run("link-requests.js")

    let css = [HeaderEntry(name: "Content-Type", value: "text/css; charset=utf-8")]
    fetcher.answer(
      0, with: ResourceResponse(status: 200, headers: css, urlList: ["https://example.org/a.css"]))
    fetcher.answer(1, with: nil)
    fetcher.answer(
      2, with: ResourceResponse(status: 404, headers: css, urlList: ["https://example.org/b.css"]))
    let text = [HeaderEntry(name: "Content-Type", value: "text/plain")]
    fetcher.answer(
      3, with: ResourceResponse(status: 200, headers: text, urlList: ["https://example.org/c.css"]))

    #expect(
      page.messages.dropFirst() == [
        "plain load true", "checked error true", "disabled error true", "later error true",
      ])
  }
}
