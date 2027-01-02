import DisplayList
import Foundation
import Layout
import StyleOutput
import Testing

@testable import SwiftEngine

/// Hit testing Layout's `mixed-inline` fragment tree (laid out with the fixed
/// width measurer: every character 16 pixels wide), whose positions its
/// `.txt` beside it spells out.
@Suite struct HitTesterTests {
  private let tester: HitTester

  init() throws {
    tester = HitTester(fragmentTree: try Fixtures.layoutFragmentTree("mixed-inline"))
  }

  @Test func findsTheTextUnderThePoint() {
    // "emphasis", at (280, 16), 128 by 16.
    #expect(tester.node(at: Point(x: 300, y: 20)) == StyledNodeID(index: 5))
  }

  @Test func findsTextInsideABrokenInlineBox() {
    // "boxed span that is long", at (319, 32), on the second line.
    #expect(tester.node(at: Point(x: 330, y: 40)) == StyledNodeID(index: 13))
  }

  @Test func findsAnInlineBoxBesideItsText() {
    // The left border and padding of the boxed span, from x 314 to 319.
    #expect(tester.node(at: Point(x: 316, y: 40)) == StyledNodeID(index: 12))
  }

  @Test func aLineWithNothingUnderThePointGivesItsBlock() {
    #expect(tester.node(at: Point(x: 700, y: 20)) == StyledNodeID(index: 2))
  }

  @Test func anAnonymousBlockGivesItsParent() {
    #expect(tester.node(at: Point(x: 600, y: 90)) == StyledNodeID(index: 18))
    #expect(tester.node(at: Point(x: 10, y: 170)) == StyledNodeID(index: 24))
  }

  @Test func theRootIsUnderEverythingInsideIt() {
    #expect(tester.node(at: Point(x: 2, y: 2)) == StyledNodeID(index: 0))
  }

  @Test func nothingIsOutsideTheRoot() {
    #expect(tester.node(at: Point(x: 900, y: 10)) == nil)
    #expect(tester.node(at: Point(x: 10, y: 400)) == nil)
  }

  @Test func theExtentReachesTheLowestFragment() throws {
    #expect(tester.contentHeight == 224)
    let nested = HitTester(fragmentTree: try Fixtures.layoutFragmentTree("nested-blocks"))
    #expect(nested.contentHeight == 284)
  }

  @Test func whatComesAfterAClampPointIsNotThere() {
    func line(_ node: Int, top: Double) -> LineFragment {
      let text = TextFragment(
        node: StyledNodeID(index: node),
        rectangle: Rectangle(left: 0, top: 0, width: 20, height: 10), baseline: 8, text: "ab")
      return LineFragment(
        rectangle: Rectangle(left: 0, top: top, width: 50, height: 10), baseline: 8,
        children: [.text(text)])
    }
    var suppressed = line(2, top: 10)
    suppressed.isSuppressed = true
    let clamped = HitTester(
      fragmentTree: FragmentTree(
        viewport: Size(width: 50, height: 50),
        root: BoxFragment(
          kind: .block, node: StyledNodeID(index: 0),
          borderBox: Rectangle(left: 0, top: 0, width: 50, height: 10),
          children: [.line(line(1, top: 0)), .line(suppressed)])))
    #expect(clamped.node(at: Point(x: 5, y: 5)) == StyledNodeID(index: 1))
    #expect(clamped.node(at: Point(x: 5, y: 15)) == nil)
    #expect(clamped.contentHeight == 10)
  }
}
