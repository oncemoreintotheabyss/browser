import StyleOutput
import Testing

@testable import SwiftEngine

/// Where scrolls come to rest among snap positions, in a snapport 600 high.
///
/// https://drafts.csswg.org/css-scroll-snap-1/#snap-mechanics
@Suite struct PageSnappingTests {
  private func snapping(
    mandatory: Bool = true, at positions: [Double], stops: Set<Double> = [],
    covered: [Double: ClosedRange<Double>] = [:]
  ) throws -> PageSnapping {
    let snaps = positions.enumerated().map { index, position in
      SnapPosition(
        node: StyledNodeID(index: index), position: position, covered: covered[position],
        alwaysStops: stops.contains(position))
    }
    return try #require(
      PageSnapping(isMandatory: mandatory, positions: snaps, snapportHeight: 600))
  }

  @Test(arguments: [(350.0, 600.0), (700, 600), (1000, 1200), (120, 0), (-50, 0), (5000, 1200)])
  func aMandatorySwipeEndsAtTheNearestPosition(end: Double, rest: Double) throws {
    let sections = try snapping(at: [1200, 0, 600])

    #expect(sections.rest(from: 0, to: end, intent: .swipe) == rest)
  }

  @Test func aLongSwipeLeavesAPositionEvenWhenItIsTheNearest() throws {
    let farApart = try snapping(at: [0, 2000])

    #expect(farApart.rest(from: 0, to: 700, intent: .swipe) == 2000)
    #expect(farApart.rest(from: 2000, to: 1300, intent: .swipe) == 0)
    #expect(farApart.rest(from: 0, to: 150, intent: .swipe) == 0)
  }

  @Test func aProximitySwipeSnapsOnlyNearAPosition() throws {
    let sections = try snapping(mandatory: false, at: [0, 2000])

    #expect(sections.rest(from: 0, to: 1900, intent: .swipe) == 2000)
    #expect(sections.rest(from: 0, to: 1000, intent: .swipe) == 1000)
  }

  @Test func anArrowKeyGoesToTheNextPositionWhenThePageMustRestAtOne() throws {
    let sections = try snapping(at: [0, 600, 1200])

    #expect(sections.rest(from: 600, to: 640, intent: .step) == 1200)
    #expect(sections.rest(from: 600, to: 560, intent: .step) == 0)
    #expect(sections.rest(from: 1200, to: 1240, intent: .step) == 1200)
  }

  @Test func anArrowKeyMovesOnFromAPositionThePageNeedNotRestAt() throws {
    let sections = try snapping(mandatory: false, at: [0, 600])

    #expect(sections.rest(from: 0, to: 40, intent: .step) == 40)
    #expect(sections.rest(from: 400, to: 440, intent: .step) == 600)
  }

  @Test func aPageKeyTakesAPositionWithinAPageBeforeANearerOneBeyondIt() throws {
    let uneven = try snapping(at: [0, 300, 620])

    #expect(uneven.rest(from: 0, to: 525, intent: .page) == 300)
    #expect(uneven.rest(from: 300, to: 825, intent: .page) == 620)
  }

  @Test func noScrollPassesACompulsoryStop() throws {
    let slides = try snapping(at: [0, 600, 1200, 1800], stops: [600, 1200])

    #expect(slides.rest(from: 0, to: 1800, intent: .swipe) == 600)
    #expect(slides.rest(from: 1800, to: 0, intent: .swipe) == 1200)
    #expect(slides.rest(from: 600, to: 1800, intent: .swipe) == 1200)
    #expect(slides.rest(from: 0, to: 1800, intent: .absolute) == 1800)
  }

  @Test func aTallAreaIsScrolledFreelyWhereItFillsTheView() throws {
    let tall = try snapping(at: [0, 2000], covered: [0: 0...1400])

    #expect(tall.rest(from: 0, to: 700, intent: .swipe) == 700)
    #expect(tall.rest(from: 700, to: 740, intent: .step) == 740)
    // Past its end the area resists, until the scroll is long enough.
    #expect(tall.rest(from: 1400, to: 1500, intent: .swipe) == 1400)
    #expect(tall.rest(from: 1400, to: 1750, intent: .swipe) == 2000)
  }

  @Test func aTallAreaWithPositionsCloseTogetherInItIsNotScrolledFreely() throws {
    let nested = try snapping(at: [0, 500, 1000], covered: [0: 0...1000])

    #expect(nested.rest(from: 0, to: 300, intent: .swipe) == 500)
  }

  @Test func anAbsoluteScrollIsLeftAloneWhenThePageNeedNotSnap() throws {
    let positions = [0.0, 600]

    #expect(
      try snapping(mandatory: false, at: positions).rest(from: 0, to: 500, intent: .absolute)
        == 500)
    #expect(try snapping(at: positions).rest(from: 0, to: 500, intent: .absolute) == 600)
  }

  @Test func aPageWithNoPositionsDoesNotSnap() {
    #expect(PageSnapping(isMandatory: true, positions: [], snapportHeight: 600) == nil)
  }
}
