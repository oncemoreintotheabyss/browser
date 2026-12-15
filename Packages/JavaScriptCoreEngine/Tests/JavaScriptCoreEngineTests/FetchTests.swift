import ScriptEngineInterface
import Testing

@MainActor
@Suite struct FetchTests {
  private func makePage(fetcher: ManualFetcher?) -> DocumentPage {
    DocumentPage(
      "bindings.html", headerRules: FakeHeaderRules(), urls: PageURLs(), fetcher: fetcher,
      url: "https://example.org/dir/page.html")
  }

  @Test func fetchSendsTheRequestTheRequestConstructorMakes() throws {
    let fetcher = ManualFetcher()
    try makePage(fetcher: fetcher).run("fetch.js")

    let request = try #require(fetcher.requests.first)
    let headers = request.headers.map { "\($0.name.lowercased()): \($0.value)" }
    #expect(request.method == "POST")
    #expect(request.url == "https://example.org/dir/data.json")
    #expect(headers == ["x-a: 1", "content-type: text/plain;charset=UTF-8"])
    #expect(request.body == Array("hi".utf8))
    #expect(request.mode == "same-origin")
    #expect(request.redirect == "manual")
    #expect(request.referrer == "client")
    #expect(fetcher.requests[2].url == "https://example.org/dir/slow")
  }

  @Test func aBodyCrossesAsItsBytes() throws {
    let fetcher = ManualFetcher()
    try makePage(fetcher: fetcher).run("fetch.js")

    #expect(fetcher.requests.count == 4)
    #expect(fetcher.requests[1].body == [0, 200, 255])
    #expect(fetcher.requests[3].body == [7, 8])
  }

  @Test func fetchResolvesWithTheResponseThePageAnswers() throws {
    let fetcher = ManualFetcher()
    let page = makePage(fetcher: fetcher)
    try page.run("fetch.js")
    let body = Array(#"{"answer":42,"name":"é"}"#.utf8)

    fetcher.answer(
      0,
      with: ResourceResponse(
        status: 200, statusText: "OK",
        headers: [HeaderEntry(name: "Content-Type", value: "application/json")], body: body,
        urlList: ["https://example.org/dir/data.json", "https://example.org/dir/moved.json#top"]))
    fetcher.answer(1, with: nil)
    fetcher.answer(2, with: ResourceResponse(status: 200, urlList: ["https://example.org/"]))

    #expect(
      page.messages == [
        "invalid TypeError",
        "aborted AbortError",
        "200 OK basic https://example.org/dir/moved.json true application/json "
          + "[object Response]",
        "json 42 é",
        "network TypeError",
      ]
    )
  }

  @Test func aRealmWithoutAFetcherHasNoFetch() throws {
    let page = makePage(fetcher: nil)
    try page.run("no-fetch.js")

    #expect(page.messages == ["undefined"])
  }
}
