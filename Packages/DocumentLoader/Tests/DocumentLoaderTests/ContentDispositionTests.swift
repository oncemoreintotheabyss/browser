import DocumentLoaderTestSupport
import Fetch
import Testing
import WebURL

@testable import DocumentLoader

/// A response's `Content-Disposition` reaches the loader's caller, which
/// decides whether to show the response or save it.
struct ContentDispositionTests {
  @Test func theTransportPassesContentDispositionOn() async throws {
    let response = try await FixtureNetwork.transport.fetch(
      WebURL("https://example.test/report.txt")!)

    #expect(response.contentDisposition == "attachment; filename=\"annual report.txt\"")
  }

  @Test func aResponseWithoutOneHasNone() async throws {
    let response = TransportResponse(
      url: WebURL("https://example.test/")!, contentType: "text/html", body: [])

    #expect(response.contentDisposition == nil)
  }
}
