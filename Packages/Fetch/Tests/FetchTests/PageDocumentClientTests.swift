import Cookies
import PageFetching
import ScriptEngineInterface
import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// The `SameSite` cookies and mixed content checks of the requests a page's documents make: its
/// own, an iframe's, and a popup's, each from its own place among its ancestors.
@MainActor
@Suite struct PageDocumentClientTests {
  /// The request that leaves for `url` when `document`, of `origin`, asks for it in the page
  /// at `page`; nil when it is blocked.
  private func sent(
    to url: String = "https://fixture.test/script", from document: ResourceClient?,
    origin: String, page: String = "https://elsewhere.test/page"
  ) async throws -> Request? {
    let network = FixtureNetwork()
    let fetcher = PageFetcher(
      fetcher: Fetcher(network: network, cookieStore: try await SiteForCookiesTests.store()),
      client: RequestClient(creationURL: WebURL(page)!))
    let request = ResourceRequest(
      url: url, mode: "no-cors", credentials: "include", origin: .tuple(origin), client: document)
    _ = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
      fetcher.fetch(request) { continuation.resume(returning: $0 != nil) }
    }
    return network.requests.first
  }

  private func hasStrictCookie(_ request: Request?) throws -> Bool {
    try #require(request).headerList.get("Cookie")?.contains("strict=1") == true
  }

  /// The page's own document, named or not, and after a script has changed its URL.
  nonisolated static let ownPaths: [String?] = [nil, "page", "page#part", "pushed"]

  @Test(arguments: ownPaths)
  func aTopLevelPageKeepsItsCookies(path: String?) async throws {
    for (site, isSameSite) in [("https://fixture.test", true), ("https://elsewhere.test", false)] {
      let document = path.map { ResourceClient(url: "\(site)/\($0)") }
      let request = try await sent(from: document, origin: site, page: "\(site)/page")
      #expect(try hasStrictCookie(request) == isSameSite)
    }
  }

  @Test(arguments: ownPaths)
  func aTopLevelPageKeepsItsMixedContentChecks(path: String?) async throws {
    for (site, isBlocked) in [("https://fixture.test", true), ("http://fixture.test", false)] {
      let document = path.map { ResourceClient(url: "\(site)/\($0)") }
      let request = try await sent(
        to: "http://fixture.test/script", from: document, origin: site, page: "\(site)/page")
      #expect((request == nil) == isBlocked)
    }
  }

  @Test func aPopupIsItsOwnTopLevelDocument() async throws {
    let popup = ResourceClient(url: "https://fixture.test/popup")
    #expect(try hasStrictCookie(await sent(from: popup, origin: "https://fixture.test")))
  }

  @Test func aFrameOnAnotherSiteIsThirdParty() async throws {
    let frame = ResourceClient(
      url: "https://fixture.test/frame", ancestorOrigins: [.tuple("https://elsewhere.test")])
    #expect(try !hasStrictCookie(await sent(from: frame, origin: "https://fixture.test")))
  }

  @Test func aFrameOfAPopupOnItsOwnSiteIsNot() async throws {
    let frame = ResourceClient(
      url: "https://www.fixture.test/frame", ancestorOrigins: [.tuple("https://fixture.test")])
    #expect(try hasStrictCookie(await sent(from: frame, origin: "https://www.fixture.test")))
  }

  @Test func aFrameAtThePagesOwnURLIsStillAFrame() async throws {
    let frame = ResourceClient(
      url: "https://fixture.test/page", ancestorOrigins: [.tuple("https://elsewhere.test")])
    let request = try await sent(
      from: frame, origin: "https://fixture.test", page: "https://fixture.test/page")
    #expect(try !hasStrictCookie(request))
  }

  @Test func anInsecureFrameInASecurePageMayNotMixContent() async throws {
    let frame = ResourceClient(
      url: "http://elsewhere.test/frame", ancestorOrigins: [.tuple("https://fixture.test")])
    let request = try await sent(
      to: "http://fixture.test/script", from: frame, origin: "http://elsewhere.test",
      page: "https://fixture.test/page")
    #expect(request == nil)
  }
}
