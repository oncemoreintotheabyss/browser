import DisplayList
import Testing
import Typesetting

@testable import SwiftEngine

/// A page nested far deeper than Swift concurrency's threads have stack for renders: style,
/// layout, and paint recurse once per level.
@Suite struct DeepNestingTests {
  @Test func aDeeplyNestedPageRenders() async throws {
    let preparation = PagePreparation(
      textMeasurer: FixedWidthTextMeasurer(),
      subresources: TransportSubresourceFetcher(transport: FixtureTransport())
    )
    let document = await preparation.prepareFully(
      try await FixtureTransport.document("deeply-nested.html"))

    let page = await preparation.render(
      document, for: Viewport(size: Size(width: 800, height: 600), scale: 1))

    #expect(page.contentSize.height > 0)
  }
}
