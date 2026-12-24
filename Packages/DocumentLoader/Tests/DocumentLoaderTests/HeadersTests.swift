import DocumentLoaderTestSupport
import Fetch
import Testing
import WebURL

@testable import DocumentLoader

/// A response's headers reach the loader's caller, which builds the document's policy
/// container from them (`Content-Security-Policy`, `Referrer-Policy`).
struct HeadersTests {
  @Test func theTransportPassesEveryHeaderOn() async throws {
    let response = try await FixtureNetwork.transport.fetch(
      WebURL("https://example.test/policies.html")!)

    #expect(response.headers.get("Content-Security-Policy") == "script-src 'self', img-src https:")
    #expect(response.headers.get("Referrer-Policy") == "no-referrer")
  }

  @Test func aResponseMadeWithoutThemHasNone() {
    let response = TransportResponse(
      url: WebURL("https://example.test/")!, contentType: "text/html", body: [])

    #expect(response.headers.isEmpty)
  }
}
