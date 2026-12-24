import DocumentLoaderTestSupport
import Testing
import WebURL

@testable import DocumentLoader

/// A response's URL list: every URL it went through, the request's first and the final one
/// last, as Fetch keeps it.
struct URLListTests {
  static let redirect = WebURL("https://example.test/redirect")!
  static let target = WebURL("https://example.test/koi8-r.html")!

  @Test func aRedirectedResponseListsEveryURL() async throws {
    let response = try await FixtureNetwork.transport.fetch(Self.redirect)

    #expect(response.urlList == [Self.redirect, Self.target])
  }

  @Test func aRedirectedStreamListsEveryURL() async throws {
    let stream = try await FixtureNetwork.transport.fetchStreaming(Self.redirect)

    #expect(stream.urlList == [Self.redirect, Self.target])
  }

  @Test func aResponseMadeWithoutAListHasOnlyItsURL() {
    let response = TransportResponse(url: Self.target, contentType: nil, body: [])

    #expect(response.urlList == [Self.target])
  }

  @Test func aTransportThatCannotStreamKeepsTheList() async throws {
    let stream = try await ListedTransport().fetchStreaming(Self.redirect)

    #expect(stream.urlList == [Self.redirect, Self.target])
  }
}

/// A transport with only `fetch`, whose response went through a redirect.
private struct ListedTransport: HTTPTransport {
  func fetch(_ url: WebURL) async throws -> TransportResponse {
    TransportResponse(
      url: URLListTests.target, contentType: nil, body: [],
      urlList: [url, URLListTests.target])
  }
}
