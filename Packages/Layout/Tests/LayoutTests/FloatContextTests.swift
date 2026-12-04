import DisplayList
import StyleOutput
import Testing

@testable import Layout

/// The float placement rules of CSS 2, section 9.5.1, on a containing block
/// from 0 to 100.
@Suite struct FloatContextTests {
  private var nextNode = 0

  private mutating func float(
    _ side: FloatSide,
    width: Double,
    height: Double,
    clear: Clear = .none
  ) -> FloatToPlace {
    nextNode += 1
    return FloatToPlace(
      node: StyledNodeID(index: nextNode),
      side: side,
      clear: clear,
      size: Size(width: width, height: height),
      containingBlockLeft: 0,
      containingBlockRight: 100
    )
  }

  @Test mutating func leftFloatsGoSideBySideThenBelow() {
    var context = FloatContext()

    let first = context.place(float(.left, width: 40, height: 20), minimumTop: 0)
    let second = context.place(float(.left, width: 40, height: 10), minimumTop: 0)
    let third = context.place(float(.left, width: 40, height: 10), minimumTop: 0)

    #expect(first == Point(x: 0, y: 0))
    #expect(second == Point(x: 40, y: 0))
    #expect(third == Point(x: 40, y: 10))
  }

  @Test mutating func rightFloatGoesRightAndLimitsLeftFloats() {
    var context = FloatContext()

    let right = context.place(float(.right, width: 70, height: 20), minimumTop: 0)
    let left = context.place(float(.left, width: 40, height: 10), minimumTop: 0)

    #expect(right == Point(x: 30, y: 0))
    #expect(left == Point(x: 0, y: 20))
  }

  @Test mutating func aFloatWiderThanItsContainingBlockSticksOutOnlyWhenAlone() {
    var context = FloatContext()

    let narrow = context.place(float(.left, width: 10, height: 5), minimumTop: 0)
    let wide = context.place(float(.left, width: 150, height: 5), minimumTop: 0)

    #expect(narrow == Point(x: 0, y: 0))
    #expect(wide == Point(x: 0, y: 5))
  }

  @Test mutating func aFloatIsNoHigherThanAnEarlierFloat() {
    var context = FloatContext()

    _ = context.place(float(.left, width: 10, height: 5), minimumTop: 30)
    let later = context.place(float(.right, width: 10, height: 5), minimumTop: 0)

    #expect(later == Point(x: 90, y: 30))
  }

  @Test mutating func clearMovesAFloatBelowTheFloatsItClears() {
    var context = FloatContext()

    _ = context.place(float(.left, width: 10, height: 50), minimumTop: 0)
    _ = context.place(float(.right, width: 10, height: 20), minimumTop: 0)
    let cleared = context.place(float(.right, width: 10, height: 5, clear: .right), minimumTop: 0)

    #expect(cleared == Point(x: 90, y: 20))
    #expect(context.clearance(.left) == 50)
    #expect(context.clearance(.both) == 50)
    #expect(context.clearance(.none) == nil)
  }

  @Test mutating func theBandIsWhatTheFloatsLeave() {
    var context = FloatContext()

    _ = context.place(float(.left, width: 30, height: 20), minimumTop: 0)
    _ = context.place(float(.right, width: 20, height: 10), minimumTop: 0)

    #expect(
      context.band(top: 0, height: 5, left: 0, right: 100)
        == FloatContext.Band(left: 30, right: 80, isShortened: true))
    #expect(context.band(top: 10, height: 5, left: 0, right: 100).width == 70)
    #expect(!context.band(top: 20, height: 5, left: 0, right: 100).isShortened)
    #expect(context.nextBottom(below: 0) == 10)
    #expect(context.lowestBottom == 20)
  }
}
