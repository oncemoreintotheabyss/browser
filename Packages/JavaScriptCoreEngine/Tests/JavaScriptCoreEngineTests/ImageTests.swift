import ScriptEngineInterface
import Testing

@MainActor
@Suite struct ImageTests {
  @Test func anImageFetchesTheLastSourceItWasGivenAsAnImage() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, url: "https://example.org/dir/page.html")
    try page.run("image-requests.js")

    let requests = fetcher.requests.map {
      [$0.url, $0.destination, $0.mode, $0.credentials, $0.referrerPolicy].joined(separator: " ")
    }
    #expect(
      requests == [
        "https://example.org/dir/a.png image cors include no-referrer",
        "https://example.org/dir/b.png image no-cors include ",
        "https://example.org/dir/d.png image cors same-origin ",
      ])
    #expect(page.messages == ["true https://example.org/dir/a.png use-credentials"])
  }

  @Test func anImageFiresLoadForAnAnswerAndErrorForANetworkError() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, url: "https://example.org/dir/page.html")
    try page.run("image-requests.js")

    let image = ResourceResponse(status: 200, urlList: ["https://example.org/dir/a.png"])
    fetcher.answer(0, with: image)
    fetcher.answer(1, with: nil)

    #expect(page.messages.dropFirst() == ["load true", "picture error"])
  }

  @Test func theImageFactoryMakesAnImageThatFetches() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, url: "https://example.org/dir/page.html")
    try page.run("new-image.js")

    #expect(fetcher.requests.map(\.url) == ["https://example.org/dir/made.png"])
    #expect(page.messages == ["true img 10 4294967295 true", "TypeError"])
  }

  @Test func anImageButtonFetchesItsSourceAsAnImage() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, url: "https://example.org/dir/page.html")
    try page.run("image-button.js")
    let image = ResourceResponse(status: 200, urlList: ["https://example.org/dir/button.png"])
    fetcher.answer(0, with: image)

    let requests = fetcher.requests.map {
      [$0.url, $0.destination, $0.mode].joined(separator: " ")
    }
    #expect(requests == ["https://example.org/dir/button.png image no-cors"])
    #expect(page.messages == ["load true"])
  }
}
