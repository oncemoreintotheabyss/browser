import DocumentLoaderTestSupport
import Testing
import WebURL

@testable import DocumentLoader

/// A response's HTTP status reaches the loader's caller, so that a subresource fetch can treat
/// an error page as a failed fetch rather than as the resource.
struct StatusTests {
  @Test func anOKResponseCarriesItsStatus() async throws {
    let response = try await FixtureNetwork.transport.fetch(
      WebURL("https://example.test/plain.txt")!)

    #expect(response.status == 200)
    #expect(response.isOK)
  }

  @Test func aNotFoundResponseIsStillAResponseButNotOK() async throws {
    let response = try await FixtureNetwork.transport.fetch(
      WebURL("https://example.test/missing.js")!)

    #expect(response.status == 404)
    #expect(!response.isOK)
  }

  @Test func aResponseMadeWithoutOneIsOK() {
    let response = TransportResponse(
      url: WebURL("https://example.test/")!, contentType: "text/html", body: [])

    #expect(response.status == 200)
  }
}
