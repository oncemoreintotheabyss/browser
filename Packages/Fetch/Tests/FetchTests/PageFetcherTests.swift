import PageFetching
import ScriptEngineInterface
import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// A page's fetches over `Fetcher` (`PageFetcher`), against `FixtureNetwork`.
@MainActor
@Suite struct PageFetcherTests {
  private let network = FixtureNetwork()

  private func fetcher(
    pageURL: String = "http://page.test/index.html", translation: PageURLTranslation = .none,
    runTask: @escaping PageFetcher.TaskRunner = { $0() }
  ) -> PageFetcher {
    PageFetcher(
      fetcher: Fetcher(network: network),
      client: RequestClient(creationURL: WebURL(pageURL)!), translation: translation,
      runTask: runTask)
  }

  private func response(
    _ request: ResourceRequest, from fetcher: PageFetcher
  ) async -> ResourceResponse? {
    await withCheckedContinuation { continuation in
      fetcher.fetch(request) { continuation.resume(returning: $0) }
    }
  }

  @Test func aRequestGoesOutFromThePage() async throws {
    let response = await response(
      ResourceRequest(url: "http://fixture.test/cors-top.txt"), from: fetcher())

    #expect(response?.type == "cors")
    #expect(response.map { String(decoding: $0.body, as: UTF8.self) }?.hasPrefix("top") == true)
    let sent = try #require(network.requests.first)
    #expect(sent.headerList.get("Origin") == "http://page.test")
    #expect(response?.requestReferrer == "http://page.test/")
  }

  /// Fetch and its policy checks tell a prefetch by the request's initiator, as its destination
  /// is empty.
  @Test(arguments: ["", "imageset", "prefetch"])
  func aRequestKeepsItsInitiator(_ initiator: String) async throws {
    _ = await response(
      ResourceRequest(url: "http://page.test/top.txt", mode: "no-cors", initiator: initiator),
      from: fetcher())

    let sent = try #require(network.requests.first)
    #expect(sent.initiator.rawValue == initiator)
    #expect(sent.destination == .none)
    let accept = sent.headerList.get("Accept")
    #expect(accept?.hasPrefix("text/html") == (initiator == "prefetch"))
  }

  @Test func aTopLevelNavigationWithNoClientIsTheBrowsers() async throws {
    let response = await response(
      ResourceRequest(
        url: "https://page.test/top.txt", mode: "navigate", credentials: "include",
        destination: "document"),
      from: fetcher(pageURL: "https://page.test/top.txt"))

    #expect(response?.status == 200)
    let sent = try #require(network.requests.first)
    #expect(sent.client == nil)
    #expect(sent.headerList.get("Sec-Fetch-Site") == "none")
    #expect(sent.headerList.get("Sec-Fetch-Dest") == "document")
    #expect(sent.headerList.get("Referer") == nil)
  }

  @Test func aTopLevelNavigationADocumentAskedForIsThatDocuments() async throws {
    _ = await response(
      ResourceRequest(
        url: "https://page.test/top.txt", mode: "navigate", credentials: "include",
        destination: "document", client: ResourceClient(url: "https://page.test/")),
      from: fetcher(pageURL: "https://page.test/"))

    let sent = try #require(network.requests.first)
    #expect(sent.client != nil)
    #expect(sent.headerList.get("Sec-Fetch-Site") == "same-origin")
  }

  /// A `link` element's icon, preload, or prefetch of a `file:` URL is refused a web page,
  /// and a local page gets it.
  @Test(arguments: [
    ("image", ""), ("font", ""), ("script", ""), ("style", ""), ("track", ""), ("", ""),
    ("", "prefetch"),
  ])
  func onlyALocalPagesLinkReadsAFile(_ destination: String, _ initiator: String) async {
    let request = ResourceRequest(
      url: Fixtures.root.appending(path: "Files/page.html").absoluteString, mode: "no-cors",
      initiator: initiator, destination: destination)

    #expect(await response(request, from: fetcher(pageURL: "https://page.test/")) == nil)
    #expect(await response(request, from: fetcher(pageURL: "file:///page.html")) != nil)
  }

  @Test func scriptsDoNotSeeAnOpaqueResponse() async {
    let response = await response(
      ResourceRequest(url: "http://fixture.test/top.txt", mode: "no-cors"), from: fetcher())

    #expect(response?.type == "opaque")
    #expect(response?.status == 0)
    #expect(response?.body.isEmpty == true)
  }

  @Test func aFailedFetchIsANetworkError() async {
    let response = await response(
      ResourceRequest(url: "http://page.test/missing"), from: fetcher())
    #expect(response == nil)
  }

  @Test func eachAnswerIsATaskOfThePage() async {
    var tasks = 0
    let fetcher = fetcher { task in
      tasks += 1
      task()
    }
    _ = await response(ResourceRequest(url: "http://page.test/top.txt"), from: fetcher)
    #expect(tasks == 1)

    await withCheckedContinuation { continuation in
      _ = fetcher.fetchStreaming(ResourceRequest(url: "http://page.test/top.txt")) { response in
        #expect(response?.head.status == 200)
        continuation.resume()
      }
    }
    #expect(tasks == 2)
  }

  @Test func urlsAreTranslatedOnTheWayOutAndBack() async {
    // The client is where the page really is, as its own URL is translated too.
    let fetcher = fetcher(
      pageURL: "http://server.test/index.html",
      translation: PageURLTranslation(
        outgoing: { WebURL("http://server.test\($0.path.serialized)") ?? $0 },
        incoming: { WebURL("http://page.test\($0.path.serialized)") ?? $0 }))
    let response = await response(
      ResourceRequest(url: "http://page.test/top.txt"), from: fetcher)

    #expect(network.requests.first?.currentURL.serialized == "http://server.test/top.txt")
    #expect(response?.url == "http://page.test/top.txt")
  }

  @Test func aClosedPagesFetchesAreNotAnswered() async throws {
    let fetcher = fetcher()
    var answers = 0
    fetcher.fetch(ResourceRequest(url: "http://page.test/top.txt")) { _ in answers += 1 }
    _ = fetcher.fetchStreaming(ResourceRequest(url: "http://page.test/top.txt")) { _ in
      answers += 1
    }
    fetcher.cancelAll()
    try await Task.sleep(for: .milliseconds(50))

    #expect(answers == 0)
  }

  @Test func aBeaconToHTTPFromHTTPSIsMixedContent() {
    let secure = fetcher(pageURL: "https://page.test/")

    #expect(secure.blocksAsMixedContent("http://page.test/log"))
    #expect(!secure.blocksAsMixedContent("https://other.test/log"))
  }
}
