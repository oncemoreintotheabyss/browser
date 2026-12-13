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

  /// `pages/meta-policies.html`: a `meta` in the head with `http-equiv` Content-Security-Policy
  /// (in any case) and a non-empty `content` adds an enforced policy, without `report-uri`;
  /// report-only, `name`, and body `meta` elements add none.
  @Test func metaElementsInTheHeadAddPolicies() async throws {
    let document = try await FixtureTransport.document("meta-policies.html")
    let headers: HeaderList = [("Content-Security-Policy", "default-src 'self'")]

    let client = FetchedDocument(document: document, body: [], headers: headers).client
    let policies = client.cspList.policies

    #expect(policies.map(\.source) == [.header, .meta, .meta])
    #expect(policies.allSatisfy { $0.disposition == .enforce })
    #expect(
      policies.map { $0.directives.map(\.name) } == [["default-src"], ["img-src"], ["style-src"]])
  }

  /// `pages/meta-referrer.html`: each `<meta name=referrer>` with a policy (legacy values
  /// mapped, in any case) sets it in turn, over the header's.
  @Test func theLastMetaReferrerSetsThePolicy() async throws {
    let document = try await FixtureTransport.document("meta-referrer.html")
    let headers: HeaderList = [("Referrer-Policy", "unsafe-url")]

    let client = FetchedDocument(document: document, body: [], headers: headers).client

    #expect(client.referrerPolicy == .noReferrer)
  }

  @Test func withoutAMetaReferrerTheHeaderSetsThePolicy() async throws {
    let document = try await FixtureTransport.document("meta-policies.html")
    let headers: HeaderList = [("Referrer-Policy", "unsafe-url")]

    let client = FetchedDocument(document: document, body: [], headers: headers).client

    #expect(client.referrerPolicy == .unsafeURL)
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
