import DisplayList
import Layout
import Paint
import StyleOutput
import Testing

/// Boxes moved along an `offset-path` (Motion Path 1).
@Suite struct OffsetPathTests {
  /// Where a 20 by 10 box at (30, 20) in a 200 by 100 block is moved to: its
  /// transform, each entry rounded to a hundredth.
  private func moved(
    container: (inout ComputedStyle) -> Void = { _ in },
    _ configure: (inout ComputedStyle) -> Void
  ) throws -> [Double] {
    var page = TestPage()
    let block = page.element(style(container))
    let box = page.element(
      style {
        $0.backgroundColor = .absolute(AbsoluteColor(red))
        configure(&$0)
      }, in: block)
    let commands = page.paint(
      PaintTests.block(
        page.root, 0, 0, 400, 400,
        children: [
          .box(
            PaintTests.block(
              block, 0, 0, 200, 100, children: [.box(PaintTests.block(box, 30, 20, 20, 10))]))
        ]))
    let transforms = commands.compactMap { command -> AffineTransform? in
      guard case .pushTransform(let transform) = command else { return nil }
      return transform
    }
    let transform = try #require(transforms.first)
    return [
      transform.scaleX, transform.shearY, transform.shearX, transform.scaleY,
      transform.translationX, transform.translationY,
    ].map { ($0 * 100).rounded() / 100 + 0 }
  }

  private func pixels(_ across: Double, _ down: Double) -> BackgroundPosition {
    BackgroundPosition(horizontal: .length(pixels: across), vertical: .length(pixels: down))
  }

  private func path(_ commands: ShapeCommand...) -> OffsetPath {
    .path(.shape(.path(PathShape(fillRule: .nonzero, commands: commands))), box: .borderBox)
  }

  private var right: OffsetPath {
    path(.move(end: ShapeEndPoint(pixels(0, 0))), .line(end: ShapeEndPoint(pixels(100, 0))))
  }

  private var down: OffsetPath {
    path(.move(end: ShapeEndPoint(pixels(0, 0))), .line(end: ShapeEndPoint(pixels(0, 100))))
  }

  /// The box's center, (40, 25), goes to a point on the path, which is
  /// measured from the box's own corner, (30, 20).
  @Test func theCenterOfTheBoxGoesOnThePath() throws {
    #expect(
      try moved {
        $0.offsetPath = right
        $0.offsetDistance = .percentage(percent: 25)
      } == [1, 0, 0, 1, 15, -5])
  }

  @Test func theBoxTurnsTheWayThePathGoes() throws {
    // (40, 25) to (30, 20), a quarter turn: x' = -y + 55, y' = x - 20.
    #expect(try moved { $0.offsetPath = down } == [0, 1, -1, 0, 55, -20])
  }

  @Test func aFixedRotationIgnoresTheWayThePathGoes() throws {
    #expect(
      try moved {
        $0.offsetPath = down
        $0.offsetRotate = OffsetRotate(isAuto: false, degrees: 0)
      } == [1, 0, 0, 1, -10, -5])
  }

  @Test func theAnchorIsThePointThatGoesOnThePath() throws {
    #expect(
      try moved {
        $0.offsetPath = right
        $0.offsetAnchor = .position(pixels(0, 0))
      } == [1, 0, 0, 1, 0, 0])
  }

  @Test func aDistancePastTheEndStopsThere() throws {
    #expect(
      try moved {
        $0.offsetPath = right
        $0.offsetDistance = .percentage(percent: 150)
      } == [1, 0, 0, 1, 90, -5])
  }

  /// A circle of radius 50 around the middle of the containing block, from
  /// its rightmost point clockwise.
  @Test func aClosedPathGoesAround() throws {
    let circle = OffsetPath.path(.shape(.circle(CircleShape())), box: .borderBox)
    let quarter = try moved {
      $0.offsetPath = circle
      $0.offsetDistance = .percentage(percent: 25)
      $0.offsetRotate = OffsetRotate(isAuto: false, degrees: 0)
    }
    #expect(quarter == [1, 0, 0, 1, 60, 75])
    #expect(
      try moved {
        $0.offsetPath = circle
        $0.offsetDistance = .percentage(percent: 125)
        $0.offsetRotate = OffsetRotate(isAuto: false, degrees: 0)
      } == quarter)
  }

  /// A path of no length is a point, which turns nothing.
  @Test func aCircleWithNoRadiusIsAPoint() throws {
    let circle = CircleShape(radius: .lengthPercentage(.zero), position: pixels(33.3, 7.7))
    #expect(
      try moved { $0.offsetPath = .path(.shape(.circle(circle)), box: .borderBox) }
        == [1, 0, 0, 1, -6.7, -17.3])
  }

  /// A box alone is its edge, from the end of its top left corner.
  @Test func theBoxOfTheContainingBlockIsAPath() throws {
    #expect(
      try moved { $0.offsetPath = .path(nil, box: .borderBox) } == [1, 0, 0, 1, -40, -25])
    let radius = LengthPercentage.length(pixels: 10)
    #expect(
      try moved(
        container: {
          $0.borderTopLeftRadius = CornerRadius(horizontal: radius, vertical: radius)
        },
        { $0.offsetPath = .path(nil, box: .borderBox) }) == [1, 0, 0, 1, -30, -25])
  }

  @Test func anInsetIsInsideTheBox() throws {
    let inset = InsetShape(
      top: .length(pixels: 5), right: .zero, bottom: .zero, left: .percentage(percent: 10))
    #expect(
      try moved { $0.offsetPath = .path(.shape(.inset(inset)), box: .borderBox) }
        == [1, 0, 0, 1, -20, -20])
  }

  /// A ray from the middle, (100, 50), to the right, 50 long.
  @Test func aRayGoesAsFarAsTheClosestSide() throws {
    let ray = OffsetRay(degrees: 90)
    #expect(
      try moved {
        $0.offsetPath = .path(.ray(ray), box: .borderBox)
        $0.offsetDistance = .percentage(percent: 100)
      } == [1, 0, 0, 1, 110, 25])
  }

  @Test func aRayThatContainsTheBoxStopsShort() throws {
    let ray = OffsetRay(degrees: 90, size: .sides, contains: true)
    #expect(
      try moved {
        $0.offsetPath = .path(.ray(ray), box: .borderBox)
        $0.offsetDistance = .percentage(percent: 100)
      } == [1, 0, 0, 1, 150, 25])
  }

  /// A ray with no place of its own starts at `offset-position`: `auto` is
  /// the box's own corner.
  @Test func aRayStartsAtTheOffsetPosition() throws {
    let ray = OffsetPath.path(.ray(OffsetRay(degrees: 90)), box: .borderBox)
    #expect(
      try moved {
        $0.offsetPath = ray
        $0.offsetPosition = .auto
      } == [1, 0, 0, 1, -10, -5])
    #expect(
      try moved {
        $0.offsetPath = ray
        $0.offsetPosition = .position(pixels(50, 40))
      } == [1, 0, 0, 1, 10, 15])
  }

  @Test func theTransformAppliesInsideTheOffset() throws {
    #expect(
      try moved {
        $0.offsetPath = down
        $0.transform = [.translate(horizontal: .length(pixels: 7), vertical: .zero)]
      } == [0, 1, -1, 0, 55, -13])
  }

  /// SVG's arc: a half circle from (0, 0) to (100, 0), over the top.
  @Test func anArcIsPartOfACircle() throws {
    let radius = LengthPercentage.length(pixels: 50)
    let arc = path(
      .move(end: ShapeEndPoint(pixels(0, 0))),
      .arc(
        end: ShapeEndPoint(pixels(100, 0)),
        ellipse: ShapeArcEllipse(
          horizontalRadius: radius, verticalRadius: radius, isClockwise: true)))
    #expect(
      try moved {
        $0.offsetPath = arc
        $0.offsetDistance = .percentage(percent: 50)
      } == [1, 0, 0, 1, 40, -55])
  }
}
