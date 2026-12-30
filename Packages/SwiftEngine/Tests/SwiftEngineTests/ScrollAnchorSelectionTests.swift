import DOM
import DisplayList
import Testing
import Typesetting

@testable import SwiftEngine

/// Which element the view is anchored to, on `scroll-anchors.html`, whose `scroll-padding-top`
/// of 50 pixels makes what counts as in view start 50 below the scroll position.
///
/// https://drafts.csswg.org/css-scroll-anchoring-1/#anchor-node-selection
@Suite struct ScrollAnchorSelectionTests {
  private let page: RenderedPage

  init() async throws {
    page = RenderedPage(
      document: try await FixtureTransport.document("scroll-anchors.html"),
      viewport: Size(width: 800, height: 600), scale: 1, textMeasurer: FixedWidthTextMeasurer())
  }

  private func anchorID(at position: Double, preferring node: NodeID? = nil) -> String? {
    page.scrollAnchor(at: position, preferring: node).flatMap {
      page.text.dom.attribute(localName: "id", namespace: nil, of: $0.node)
    }
  }

  @Test func theTopOfThePageHasNoAnchor() {
    #expect(page.scrollAnchor(at: 0) == nil)
  }

  @Test func theFirstBoxWhollyInViewIsTheAnchor() {
    // Fixed and sticky boxes, and those in an `overflow-anchor: none`, are passed over.
    #expect(anchorID(at: 100) == "next")
    #expect(anchorID(at: 350) == "next")
  }

  @Test func aBoxPartlyInViewIsTheAnchorWhenNothingInsideItIsInView() {
    #expect(anchorID(at: 600) == "tall")
    // Its last line, 1000 to 1040, is partly above the view; its `b` is inline.
    #expect(anchorID(at: 960) == "text")
    #expect(anchorID(at: 1010) == "end")
  }

  @Test func theAnchorRemembersHowFarBelowTheViewsTopItWas() throws {
    let anchor = try #require(page.scrollAnchor(at: 100))

    #expect(anchor.offset == 300)
    #expect(page.scrollPosition(keeping: anchor) == 100)
  }

  @Test func thePreferredNodesBoxIsTheAnchorWhileItIsInView() throws {
    let match = try #require(page.text.matches(of: "needle").first)
    let node = page.text.boundaryPoint(for: TextPosition(node: match.node, offset: 0)).node

    #expect(anchorID(at: 600, preferring: node) == "text")
    #expect(anchorID(at: 1010, preferring: node) == "end")
  }
}
