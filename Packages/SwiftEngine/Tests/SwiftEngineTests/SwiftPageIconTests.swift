import EngineInterface
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// A Swift page fetches its document's best icon through its own transport.
@MainActor
@Suite struct SwiftPageIconTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  private func url(_ name: String) -> URL {
    URL(string: FixtureTransport.url(name).serialized)!
  }

  @Test func fetchesTheSmallestIconAtLeastThePreferredSize() async throws {
    page.load(url("icons.html"))
    try await wait { page.icon != nil }

    let icon = try #require(page.icon)
    #expect(icon.url == URL(string: "https://example.test/assets/icon-64.png"))
    #expect(icon.data == (try Data(contentsOf: Fixtures.page("icon-64.png"))))
  }

  @Test func aPageWithoutAnIconThatLoadsHasNone() async throws {
    page.load(url("icons.html"))
    try await wait { page.icon != nil }

    page.load(url("first.html"))
    try await wait { !page.isLoading && page.icon == nil }

    #expect(page.icon == nil)
  }
}
