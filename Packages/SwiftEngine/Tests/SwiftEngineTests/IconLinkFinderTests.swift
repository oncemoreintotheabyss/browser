import EngineInterface
import Foundation
import Testing

@testable import SwiftEngine

/// Finding the icons a document names in its `link` elements.
@Suite struct IconLinkFinderTests {
  @Test func findsIconLinksResolvedAgainstTheBaseURL() async throws {
    let document = try await FixtureTransport.document("icons.html")

    let links = IconLinkFinder(document: document).links

    #expect(
      links == [
        IconLink(
          url: URL(string: "https://example.test/assets/icon-32.png")!,
          rel: "shortcut icon",
          sizes: "32x32"),
        IconLink(
          url: URL(string: "https://example.test/assets/icon-64.png")!,
          rel: "icon",
          sizes: "64x64"),
      ])
  }

  @Test func aDocumentWithoutIconsHasNone() async throws {
    let document = try await FixtureTransport.document("first.html")

    #expect(IconLinkFinder(document: document).links.isEmpty)
  }
}
