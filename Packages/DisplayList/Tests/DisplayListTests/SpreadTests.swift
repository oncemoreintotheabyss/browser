import DisplayList
import Testing

/// The shape of a box shadow with a spread: CSS Backgrounds 3, section 4.2.
@Suite struct SpreadTests {
  private func box(radius: Double) -> RoundedRectangle {
    RoundedRectangle(
      rectangle: Rectangle(left: 10, top: 10, width: 100, height: 100), radius: radius)
  }

  @Test func everyEdgeMovesOut() {
    #expect(
      box(radius: 0).spread(by: 5)
        == RoundedRectangle(rectangle: Rectangle(left: 5, top: 5, width: 110, height: 110)))
  }

  @Test func eachEdgeMovesByItsOwnDistance() {
    let spread = box(radius: 20).spread(top: 1, right: 2, bottom: -3, left: 4)
    #expect(spread.rectangle == Rectangle(left: 6, top: 9, width: 106, height: 98))
    #expect(spread.topLeft == Size(width: 24, height: 21))
    #expect(spread.bottomRight == Size(width: 22, height: 17))
  }

  @Test func aRadiusLargerThanTheSpreadGrowsByAllOfIt() {
    #expect(box(radius: 20).spread(by: 5).topLeft == Size(width: 25, height: 25))
  }

  @Test func aSmallRadiusGrowsByLess() {
    // ratio 10 / 20, coverage 2 * 10 / 100:
    // 10 + 20 * (1 - 0.5^3 * (1 - 0.2^3)) = 27.52.
    let radius = box(radius: 10).spread(by: 20).topLeft
    #expect(abs(radius.width - 27.52) < 1e-9)
    #expect(abs(radius.height - 27.52) < 1e-9)
  }

  @Test func aCircleStaysOne() {
    #expect(box(radius: 50).spread(by: 100).topLeft == Size(width: 150, height: 150))
  }

  @Test func aNegativeSpreadShrinksTheRadiiToSquare() {
    #expect(box(radius: 8).spread(by: -3).topLeft == Size(width: 5, height: 5))
    #expect(box(radius: 8).spread(by: -10).topLeft == .zero)
  }
}
