import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// Who may fetch a `file:` URL.
@Suite struct LocalFileAccessTests {
  private func response(
    fromPageAt pageURL: String?, srcdocAncestorURL: String? = nil,
    destination: Destination = .none
  ) async throws -> Response {
    let file = Fixtures.root.appending(path: "Files/page.html").absoluteString
    var request = Request(url: try #require(WebURL(file)))
    request.mode = destination == .iframe ? .navigate : .noCORS
    request.destination = destination
    request.client = pageURL.flatMap { WebURL($0) }.map { RequestClient(creationURL: $0) }
    request.client?.srcdocAncestorURL = srcdocAncestorURL.flatMap { WebURL($0) }
    return await Fetcher(network: FixtureNetwork()).fetch(request)
  }

  @Test func aWebPageMayNot() async throws {
    #expect(try await response(fromPageAt: "https://page.test/").networkError?.kind == .blocked)
    let srcdoc = try await response(
      fromPageAt: "about:srcdoc", srcdocAncestorURL: "https://page.test/")
    #expect(srcdoc.networkError?.kind == .blocked)
  }

  @Test(arguments: [Destination.font, .iframe, .image, .object, .script, .style])
  func norMayItsElements(_ destination: Destination) async throws {
    let web = try await response(fromPageAt: "https://page.test/", destination: destination)
    #expect(web.networkError?.kind == .blocked)
    let local = try await response(fromPageAt: "file:///page.html", destination: destination)
    #expect(!local.isNetworkError)
  }

  @Test func aFileAndTheBrowserMay() async throws {
    #expect(try await !response(fromPageAt: "file:///page.html").isNetworkError)
    #expect(
      try await !response(fromPageAt: "about:srcdoc", srcdocAncestorURL: "file:///page.html")
        .isNetworkError)
    #expect(try await !response(fromPageAt: nil).isNetworkError)
  }
}
