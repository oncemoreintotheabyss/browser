import Testing

@testable import SwiftEngine

/// Which bands to draw ahead of the scroll when a band comes into view.
@Suite struct BandsAheadTests {
  @Test func scrollingDownDrawsTheNextBandsBelow() {
    var ahead = BandsAhead(count: 2)

    _ = ahead.bands(afterShowing: 3, of: 10)
    let next = ahead.bands(afterShowing: 4, of: 10)

    #expect(next == [5, 6])
  }

  @Test func scrollingUpDrawsTheBandsAbove() {
    var ahead = BandsAhead(count: 2)

    _ = ahead.bands(afterShowing: 6, of: 10)
    let next = ahead.bands(afterShowing: 5, of: 10)

    #expect(next == [4, 3])
  }

  @Test func theFirstBandShownLooksDownAndNothingLiesPastTheEnds() {
    var ahead = BandsAhead(count: 2)

    #expect(ahead.bands(afterShowing: 0, of: 10) == [1, 2])
    #expect(ahead.bands(afterShowing: 9, of: 10) == [])
    _ = ahead.bands(afterShowing: 2, of: 10)
    #expect(ahead.bands(afterShowing: 1, of: 10) == [0])
  }
}
