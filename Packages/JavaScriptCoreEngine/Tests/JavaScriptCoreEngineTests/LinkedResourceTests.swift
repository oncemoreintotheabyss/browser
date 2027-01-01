import ScriptEngineInterface
import Testing

/// A connected `link` element whose `rel` is `icon` or `preload` fetches its `href` with the
/// link type's destination, and a preload fires `load` or `error` (#3909).
@MainActor
@Suite struct LinkedResourceTests {
  private func run(_ fetcher: ManualFetcher) throws -> DocumentPage {
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, mimeTypes: PageMIMETypes(),
      url: "https://example.org/dir/page.html")
    try page.run("link-resources.js")
    return page
  }

  @Test func aConnectedLinkFetchesWithItsTypesDestination() throws {
    let fetcher = ManualFetcher()
    let page = try run(fetcher)

    let requests = fetcher.requests.map {
      [
        $0.url.replacing("https://example.org/dir/", with: ""), $0.destination, $0.mode,
        $0.credentials, $0.integrity, $0.referrerPolicy,
      ].joined(separator: " ")
    }
    #expect(
      requests == [
        "icon.png image no-cors include  ",
        "script.js script no-cors include  origin",
        "font.woff2 font cors same-origin sha256-abc ",
        "data.json  cors include  ",
        "typed.png image no-cors include  ",
        "late.css style no-cors include  ",
        "first.vtt track no-cors include  ",
        "second.vtt track no-cors include  ",
        "switched.css style no-cors include  ",
      ])
    #expect(page.messages == ["track true", "true,true,true,false"])
  }

  /// The page's fetcher checks each request against its client's policies, and keeps a web
  /// page from reading `file:` URLs, so every link's request names its document.
  @Test func everyLinksRequestNamesItsDocument() throws {
    let fetcher = ManualFetcher()
    _ = try run(fetcher)

    let documents = fetcher.requests.map { $0.client?.url }
    #expect(documents.allSatisfy { $0 == "https://example.org/dir/page.html" })
    #expect(!documents.isEmpty)
  }

  /// Any response loads a preload, whatever its status, even once the link has another `href`:
  /// only a network error is an error. An icon fires nothing.
  @Test func aPreloadFiresLoadForAnyResponseAndErrorForANetworkError() throws {
    let fetcher = ManualFetcher()
    let page = try run(fetcher)
    let before = page.messages.count

    let missing = ResourceResponse(status: 404, headers: [], urlList: ["https://example.org/a"])
    for index in [0, 1, 6, 7] { fetcher.answer(index, with: missing) }
    fetcher.answer(2, with: nil)

    #expect(
      page.messages.dropFirst(before) == [
        "script load true", "moved load true", "moved load true", "font error true",
      ])
  }

  /// A `prefetch` has no destination, so its initiator says what it is. It fetches again when
  /// its `href` or `crossorigin` changes, and fires the events a preload does (#4166).
  @Test func aPrefetchNamesItselfByItsInitiator() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, mimeTypes: PageMIMETypes(),
      url: "https://example.org/dir/page.html")
    try page.run("link-prefetch.js")

    let requests = fetcher.requests.map {
      [
        $0.url.replacing("https://example.org/dir/", with: ""), $0.initiator, $0.destination,
        $0.mode, $0.referrerPolicy,
      ].joined(separator: " ")
    }
    #expect(
      requests == [
        "next.html prefetch  no-cors no-referrer",
        "later.html prefetch  no-cors no-referrer",
        "later.html prefetch  cors no-referrer",
        "sheet.css  style no-cors ",
      ])
    #expect(page.messages == ["true"])

    let missing = ResourceResponse(status: 404, headers: [], urlList: ["https://example.org/a"])
    fetcher.answer(0, with: missing)
    fetcher.answer(1, with: nil)
    #expect(page.messages.dropFirst() == ["prefetch load", "prefetch error"])
  }

  /// A preload that its `load` handler turns into a stylesheet is fetched as one, once.
  @Test func aPreloadThatBecomesAStylesheetIsFetchedAsOne() throws {
    let fetcher = ManualFetcher()
    let page = try run(fetcher)
    let css = [HeaderEntry(name: "Content-Type", value: "text/css")]
    let sheet = ResourceResponse(status: 200, headers: css, urlList: ["https://example.org/a.css"])

    fetcher.answer(8, with: sheet)

    #expect(page.messages.last == "switched load preload")
    #expect(fetcher.requests.count == 10)
    #expect(fetcher.requests.last?.url == "https://example.org/dir/switched.css")
    fetcher.answer(9, with: sheet)
    #expect(page.messages.last == "switched load stylesheet")
    #expect(fetcher.requests.count == 10)
  }
}
