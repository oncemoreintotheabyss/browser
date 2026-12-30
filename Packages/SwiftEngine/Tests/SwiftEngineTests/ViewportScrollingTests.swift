import DisplayList
import SwiftUI
import Testing
import Typesetting

@testable import SwiftEngine

/// The root element's scrolling properties, which apply to the page's scroll view.
@Suite struct ViewportScrollingTests {
  private func scrolling(of name: String) async throws -> ViewportScrolling {
    RenderedPage(
      document: try await FixtureTransport.document(name),
      viewport: Size(width: 800, height: 600), scale: 1, textMeasurer: FixedWidthTextMeasurer()
    ).viewportScrolling
  }

  @Test func aPageHasTheSystemsScrollIndicators() async throws {
    #expect(try await scrolling(of: "tall.html").indicators == .automatic)
  }

  @Test func scrollbarWidthNoneOnTheRootHidesThem() async throws {
    #expect(try await scrolling(of: "scrollbar-width-none.html").indicators == .never)
  }

  @Test func scrollbarWidthOnTheBodyIsNotTheViewports() async throws {
    #expect(
      try await scrolling(of: "scrollbar-width-none-on-body.html").indicators == .automatic)
  }
}
