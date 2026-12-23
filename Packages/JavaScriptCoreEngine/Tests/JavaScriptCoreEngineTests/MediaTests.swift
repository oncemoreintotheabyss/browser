import ScriptEngineInterface
import Testing

/// A `video` or `audio` element fetches its `src` as its media, and with no media playback
/// yet, fires `error` whatever the answer (#2479).
@MainActor
@Suite struct MediaTests {
  @Test func aMediaElementFetchesTheLastSourceItWasGivenAsItsMedia() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, url: "https://example.org/dir/page.html")
    try page.run("media-requests.js")

    let requests = fetcher.requests.map {
      [$0.url, $0.destination, $0.mode, $0.credentials].joined(separator: " ")
    }
    #expect(
      requests == [
        "https://example.org/dir/movie.mp4 video cors include",
        "https://example.org/dir/sound.mp3 audio no-cors include",
        "https://example.org/dir/anonymous.mp3 audio cors same-origin",
      ])
    #expect(
      page.messages == [
        "true true true https://example.org/dir/movie.mp4 use-credentials anonymous"
      ])
  }

  @Test func aMediaElementFiresErrorForAnAnswerAndForANetworkError() throws {
    let fetcher = ManualFetcher()
    let page = DocumentPage(
      "bindings.html", urls: PageURLs(), fetcher: fetcher, url: "https://example.org/dir/page.html")
    try page.run("media-requests.js")

    let movie = ResourceResponse(status: 200, urlList: ["https://example.org/dir/movie.mp4"])
    fetcher.answer(0, with: movie)
    fetcher.answer(1, with: nil)

    #expect(page.messages.dropFirst() == ["video error true", "audio error true"])
  }
}
