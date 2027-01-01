import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// Who may fetch a `file:` URL: `file:` pages and the browser itself, and nobody else.
@Suite struct LocalFileAccessTests {
  static let destinations: [Destination] = [
    .none, .document, .embed, .font, .frame, .iframe, .image, .object, .script, .style, .video,
  ]

  /// A request for `url` as a page's `destination` element makes it.
  private func request(
    for url: String, fromPageAt pageURL: String?, destination: Destination = .none
  ) throws -> Request {
    var request = Request(url: try #require(WebURL(url)))
    request.mode = destination.isNavigation ? .navigate : .noCORS
    request.destination = destination
    request.client = try pageURL.map { RequestClient(creationURL: try #require(WebURL($0))) }
    return request
  }

  private func fetch(_ request: Request) async -> Response {
    await Fetcher(network: FixtureNetwork()).fetch(request)
  }

  private static var file: String {
    Fixtures.root.appending(path: "Files/page.html").absoluteString
  }

  @Test(arguments: destinations)
  func aWebPageMayNot(_ destination: Destination) async throws {
    let request = try request(
      for: Self.file, fromPageAt: "https://page.test/", destination: destination)
    #expect(await fetch(request).networkError?.kind == .blocked)
  }

  @Test(arguments: destinations)
  func aLocalPageMay(_ destination: Destination) async throws {
    let request = try request(
      for: Self.file, fromPageAt: "file:///page.html", destination: destination)
    #expect(await !fetch(request).isNetworkError)
  }

  @Test(arguments: [
    "about:blank", "about:srcdoc", "blob:https://page.test/0b9d", "blob:null/0b9d",
    "data:text/html,page",
  ])
  func norMayADocumentAWebPageMakes(at url: String) async throws {
    for destination in Self.destinations {
      let request = try request(for: Self.file, fromPageAt: url, destination: destination)
      #expect(await fetch(request).networkError?.kind == .blocked)
    }
  }

  @Test func aSrcdocDocumentMayWhenItsPageMay() async throws {
    var request = try request(for: Self.file, fromPageAt: "about:srcdoc")
    request.client?.srcdocAncestorURL = WebURL("https://page.test/")
    #expect(await fetch(request).networkError?.kind == .blocked)
    request.client?.srcdocAncestorURL = WebURL("file:///page.html")
    #expect(await !fetch(request).isNetworkError)
  }

  @Test(arguments: destinations)
  func aRequestFromNobodyMayNot(_ destination: Destination) async throws {
    let request = try request(for: Self.file, fromPageAt: nil, destination: destination)
    #expect(await fetch(request).networkError?.kind == .blocked)
  }

  @Test func theAddressBarMay() async throws {
    let url = try #require(WebURL(Self.file))
    #expect(await !fetch(.navigation(to: url)).isNetworkError)
  }

  @Test(arguments: destinations)
  func noRedirectLeadsToAFile(_ destination: Destination) async throws {
    let redirect = "https://page.test/file-redirect"
    for page in ["https://page.test/", "file:///page.html", nil] {
      let request = try request(for: redirect, fromPageAt: page, destination: destination)
      #expect(await fetch(request).networkError?.message == "redirected to a file: URL")
    }
  }

  @Test func norDoesOneFromFetchOrTheAddressBar() async throws {
    let url = try #require(WebURL("https://page.test/file-redirect"))
    #expect(
      await fetch(.navigation(to: url)).networkError?.message == "redirected to a file: URL")
    for mode in [RequestMode.cors, .sameOrigin] {
      var request = try request(for: url.serialized, fromPageAt: "https://page.test/")
      request.mode = mode
      request.origin = .origin(url.origin)
      #expect(await fetch(request).networkError?.message == "redirected to a file: URL")
    }
  }
}
