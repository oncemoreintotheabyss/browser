import Fetch
import Testing
import Typesetting
import WebSecurity
import WebURL

@testable import SwiftEngine

/// Each document's request client, made from its response's headers and set on every request
/// for its stylesheets and images, so Fetch enforces the document's Content Security Policy,
/// mixed content, and upgrade-insecure-requests on them.
@Suite struct DocumentRequestClientTests {
  static let url = WebURL("https://example.test/page.html")!

  @Test func theClientCarriesTheResponsesPolicies() {
    let headers: HeaderList = [
      ("Content-Security-Policy", "img-src 'none'"),
      ("Content-Security-Policy", "upgrade-insecure-requests"),
      ("Content-Security-Policy-Report-Only", "style-src 'self'"),
      ("Referrer-Policy", "no-referrer"),
    ]

    let client = RequestClient.document(at: Self.url, headers: headers)

    #expect(client.creationURL == Self.url)
    #expect(client.cspList.policies.map(\.disposition) == [.enforce, .enforce, .report])
    #expect(client.insecureRequestsPolicy.upgradesRequests)
    #expect(client.referrerPolicy == .noReferrer)
  }

  @Test func aResponseWithoutPoliciesGivesAClientWithNone() {
    let client = RequestClient.document(at: Self.url, headers: [])

    #expect(client.cspList.policies.isEmpty)
    #expect(!client.insecureRequestsPolicy.upgradesRequests)
  }

  @Test func everyImageAndStylesheetRequestCarriesTheClient() async throws {
    let fetcher = RecordingSubresourceFetcher()
    let preparation = PagePreparation(
      textMeasurer: FixedWidthTextMeasurer(), subresources: fetcher)
    let headers: HeaderList = [("Content-Security-Policy", "img-src 'none'")]

    for name in ["images.html", "linked.html"] {
      let document = try await FixtureTransport.document(name)
      let client = RequestClient.document(at: document.url, headers: headers)
      _ = await preparation.prepareFully(document, client: client)
    }

    let destinations = Set(fetcher.requests.map(\.destination))
    #expect(destinations == [.image, .style])
    #expect(fetcher.requests.allSatisfy { $0.client?.cspList.policies.count == 1 })
  }
}
