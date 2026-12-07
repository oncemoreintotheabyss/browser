import DisplayList
import Foundation
import Layout
import Paint
import StyleOutput
import Testing

/// Gradients as background images: the geometry CSS Images gives them in
/// a 40 by 20 box at the origin, without repeating.
@Suite struct GradientTests {
  private let redColor = StyleColor.absolute(AbsoluteColor(red))
  private let blueColor = StyleColor.absolute(AbsoluteColor(blue))

  /// The one gradient painted for a box with `gradient` as its background.
  private func painted(_ gradient: ImageGradient) -> Gradient? {
    var page = TestPage()
    let node = page.element(
      style {
        $0.backgroundImage = [.gradient(gradient)]
        $0.backgroundRepeat = [BackgroundRepeat(horizontal: .noRepeat, vertical: .noRepeat)]
      })
    let root = block(page.root, 0, 0, 100, 50, children: [.box(block(node, 0, 0, 40, 20))])
    for case .fillGradient(_, let gradient) in page.paint(root) {
      return gradient
    }
    return nil
  }

  private func linear(_ direction: GradientDirection, _ stops: [ColorStop], repeating: Bool = false)
    -> Gradient?
  {
    painted(.linear(LinearGradient(direction: direction, stops: stops, isRepeating: repeating)))
  }

  @Test func defaultLinearGoesTopToBottomThroughTheCenter() {
    let gradient = linear(.toBottom, [ColorStop(color: redColor), ColorStop(color: blueColor)])

    #expect(
      gradient
        == .linear(
          start: Point(x: 20, y: 0), end: Point(x: 20, y: 20),
          stops: [GradientStop(offset: 0, color: red), GradientStop(offset: 1, color: blue)]))
  }

  @Test func towardACornerPutsTheMiddleLineThroughTheOtherCorners() throws {
    let gradient = try #require(
      linear(
        .toward(horizontal: .right, vertical: .top),
        [ColorStop(color: redColor), ColorStop(color: blueColor)]))
    guard case .linear(let start, let end, _) = gradient else {
      Issue.record("not linear")
      return
    }
    let middle = Point(x: (start.x + end.x) / 2, y: (start.y + end.y) / 2)
    let direction = (x: end.x - start.x, y: end.y - start.y)
    // The top-left corner, (0, 0), is on the line through the middle,
    // perpendicular to the gradient line.
    let dot = (0 - middle.x) * direction.x + (0 - middle.y) * direction.y
    #expect(abs(dot) < 1e-9)
    #expect(direction.x > 0 && direction.y < 0)
  }

  @Test func stopsWithoutPositionsAreSpreadEvenly() throws {
    let gradient = linear(
      .angle(degrees: 90),
      [
        ColorStop(color: redColor), ColorStop(color: .absolute(AbsoluteColor(green))),
        ColorStop(color: blueColor),
      ])

    guard case .linear(_, _, let stops)? = gradient else {
      Issue.record("not linear")
      return
    }
    #expect(stops.map(\.offset) == [0, 0.5, 1])
  }

  @Test func stopsPastTheEndMoveTheEndOfTheLine() {
    let gradient = linear(
      .angle(degrees: 90),
      [
        ColorStop(color: redColor, position: .length(pixels: 20)),
        ColorStop(color: blueColor, position: .length(pixels: 80)),
      ])

    // The line is 40 long, from x 0 to 40; the stops at 0.5 and 2 move
    // its end to x 80.
    #expect(
      gradient
        == .linear(
          start: Point(x: 0, y: 10), end: Point(x: 80, y: 10),
          stops: [GradientStop(offset: 0.25, color: red), GradientStop(offset: 1, color: blue)]))
  }

  @Test func repeatingLinearRepeatsTheStopsAlongTheLine() {
    let gradient = linear(
      .angle(degrees: 90),
      [
        ColorStop(color: redColor, position: .length(pixels: 0)),
        ColorStop(color: blueColor, position: .length(pixels: 20)),
      ],
      repeating: true)

    guard case .linear(_, _, let stops)? = gradient else {
      Issue.record("not linear")
      return
    }
    #expect(stops.map(\.offset) == [0, 0.5, 0.5, 1])
    #expect(stops.map(\.color) == [red, blue, red, blue])
  }

  @Test func ellipseToTheFarthestCornerIsTheFarthestSidesTimesRootTwo() {
    let gradient = painted(
      .radial(
        RadialGradient(
          shape: .ellipse, size: .farthestCorner,
          position: BackgroundPosition(
            horizontal: .percentage(percent: 50), vertical: .percentage(percent: 50)),
          stops: [ColorStop(color: redColor), ColorStop(color: blueColor)])))

    #expect(
      gradient
        == .radial(
          center: Point(x: 20, y: 10),
          radii: Size(width: 20 * 2.squareRoot(), height: 10 * 2.squareRoot()),
          stops: [GradientStop(offset: 0, color: red), GradientStop(offset: 1, color: blue)]))
  }

  @Test func circleToTheClosestSide() {
    let gradient = painted(
      .radial(
        RadialGradient(
          shape: .circle, size: .closestSide, position: .topLeft,
          stops: [ColorStop(color: redColor), ColorStop(color: blueColor)])))

    guard case .radial(let center, let radii, _)? = gradient else {
      Issue.record("not radial")
      return
    }
    #expect(center == Point(x: 0, y: 0))
    #expect(radii == Size(width: 0, height: 0))
  }

  @Test func conicStartsAtItsAngleAroundItsCenter() {
    let gradient = painted(
      .conic(
        ConicGradient(
          from: 90,
          position: BackgroundPosition(
            horizontal: .percentage(percent: 25), vertical: .percentage(percent: 50)),
          stops: [
            .init(color: redColor), .init(color: blueColor, turns: 0.25), .init(color: redColor),
          ])))

    #expect(
      gradient
        == .conic(
          center: Point(x: 10, y: 10), startAngle: 90,
          stops: [
            GradientStop(offset: 0, color: red), GradientStop(offset: 0.25, color: blue),
            GradientStop(offset: 1, color: red),
          ]))
  }
}
