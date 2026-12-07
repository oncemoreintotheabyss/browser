import EngineInterface
import Testing

/// Moving from match to match, the same in every engine.
struct FindResultTests {
  @Test
  func `a new search starts at the first match, or the last going backward`() {
    #expect(FindResult.moving(from: nil, matchCount: 3, direction: .forward).currentMatch == 0)
    #expect(FindResult.moving(from: nil, matchCount: 3, direction: .backward).currentMatch == 2)
  }

  @Test
  func `moving wraps around at either end`() {
    #expect(FindResult.moving(from: 2, matchCount: 3, direction: .forward).currentMatch == 0)
    #expect(FindResult.moving(from: 0, matchCount: 3, direction: .backward).currentMatch == 2)
    #expect(FindResult.moving(from: 1, matchCount: 3, direction: .forward).currentMatch == 2)
  }

  @Test
  func `with no matches there is no current match`() {
    let result = FindResult.moving(from: nil, matchCount: 0, direction: .forward)

    #expect(result == FindResult(matchCount: 0, currentMatch: nil))
    #expect(FindResult.none.matchCount == 0)
  }
}
