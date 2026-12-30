import Foundation
import StyleOutput
import Testing

/// `StyledTree.zoomed()`: each element's lengths multiplied by its effective zoom.
@Suite struct ZoomedTreeTests {
  private func zoomed() throws -> StyledTree {
    try Fixture.zoomedTree.styledTree().zoomed()
  }

  private func node(_ path: Int..., in tree: StyledTree) throws -> StyledNodeID {
    try path.reduce(#require(tree.root)) { tree.children(of: $0)[$1] }
  }

  @Test func leavesWhatIsOutsideTheZoomedElementAlone() throws {
    let tree = try zoomed()
    let root = tree.style(of: try node(in: tree))

    #expect(root.fontSize == 16)
    #expect(root.marginTop == .length(pixels: 8))
  }

  @Test func scalesTheElementsLengths() throws {
    let tree = try zoomed()
    let style = tree.style(of: try node(0, in: tree))

    #expect(style.fontSize == 32)
    #expect(style.maxHeight == .length(pixels: 1200))
    #expect(style.maxWidth == .length(pixels: 600))
    #expect(style.minHeight == .length(pixels: 100))
    #expect(style.width == .length(pixels: 200))
    #expect(style.zoom == 2)
  }

  @Test func scalesLengthsInsideMathFunctionsAndNotPercentages() throws {
    let tree = try zoomed()
    let padding = tree.style(of: try node(0, in: tree)).paddingLeft

    #expect(padding.resolved(against: 100) == 41)
    #expect(padding.resolved(against: 1000) == 100)
  }

  @Test func scalesDescendantsByTheProductOfTheZooms() throws {
    let tree = try zoomed()
    let inside = tree.style(of: try node(0, 2, in: tree))

    #expect(tree.style(of: try node(0, 1, in: tree)).fontSize == 30)
    #expect(tree.style(of: try node(0, 1, in: tree)).zoom == 3)
    #expect(inside.fontSize == 20)
    #expect(inside.lineHeight == .length(pixels: 24))
    #expect(inside.tabSize == .length(pixels: 40))
    #expect(tree.style(of: try node(0, 3, in: tree)).fontSize == 10)
    #expect(tree.style(of: try node(0, 3, in: tree)).zoom == 1)
  }

  @Test func scalesTheNaturalSizeOfReplacedContentAndNotItsPixels() throws {
    let tree = try zoomed()
    let content = tree.replacedContent(of: try node(0, 1, in: tree))

    #expect(
      content
        == ReplacedContent(
          image: 1, naturalWidth: 120, naturalHeight: 90, pixelWidth: 40, pixelHeight: 30))
  }

  @Test func appliesOnlyOnce() throws {
    let tree = try zoomed()

    #expect(tree.zoomed() == tree)
  }

  @Test func changesNothingWithoutZoom() throws {
    let tree = try Fixture.nestedBlocks.styledTree()

    #expect(tree.zoomed() == tree)
  }

  static let scaledPaths: [(path: OffsetPath, scaled: OffsetPath)] = [
    (
      .path(.ray(OffsetRay(degrees: 45, position: point(1, 2))), box: .borderBox),
      .path(.ray(OffsetRay(degrees: 45, position: point(2, 4))), box: .borderBox)
    ),
    (
      .path(.shape(.circle(circle(radius: 5, at: point(1, 2)))), box: .contentBox),
      .path(.shape(.circle(circle(radius: 10, at: point(2, 4)))), box: .contentBox)
    ),
    (
      .path(.shape(.ellipse(ellipse(radius: 5, at: point(1, 2)))), box: .borderBox),
      .path(.shape(.ellipse(ellipse(radius: 10, at: point(2, 4)))), box: .borderBox)
    ),
    (
      .path(.shape(.inset(inset(1))), box: .borderBox),
      .path(.shape(.inset(inset(2))), box: .borderBox)
    ),
    (
      .path(.shape(.polygon(PolygonShape(rounding: 3, vertices: [point(1, 2)]))), box: .borderBox),
      .path(.shape(.polygon(PolygonShape(rounding: 6, vertices: [point(2, 4)]))), box: .borderBox)
    ),
    (
      .path(
        .shape(.path(PathShape(commands: [.move(end: ShapeEndPoint(point(1, 2)))]))),
        box: .borderBox),
      .path(
        .shape(.path(PathShape(commands: [.move(end: ShapeEndPoint(point(2, 4)))]))),
        box: .borderBox)
    ),
  ]

  @Test(arguments: scaledPaths)
  func scalesEveryKindOfOffsetPath(path: OffsetPath, scaled: OffsetPath) {
    var style = ComputedStyle()
    style.zoom = 2
    style.offsetPath = path
    var tree = StyledTree()
    let root = tree.setRoot(style: style, origin: .init(node: 1))

    #expect(tree.zoomed().style(of: root).offsetPath == scaled)
  }

  private static func point(_ across: Double, _ down: Double) -> BackgroundPosition {
    BackgroundPosition(horizontal: .length(pixels: across), vertical: .length(pixels: down))
  }

  private static func circle(radius: Double, at center: BackgroundPosition) -> CircleShape {
    CircleShape(radius: .lengthPercentage(.length(pixels: radius)), position: center)
  }

  private static func ellipse(radius: Double, at center: BackgroundPosition) -> EllipseShape {
    EllipseShape(
      horizontalRadius: .lengthPercentage(.length(pixels: radius)),
      verticalRadius: .extent(.farthestSide), position: center)
  }

  private static func inset(_ pixels: Double) -> InsetShape {
    let side = LengthPercentage.length(pixels: pixels)
    let corner = CornerRadius(horizontal: side, vertical: side)
    return InsetShape(
      top: side, right: side, bottom: side, left: side,
      corners: InsetShape.Corners(
        topLeft: corner, topRight: corner, bottomRight: corner, bottomLeft: corner))
  }

  /// `every-property-zoomed.json` is `every-property.json`, whose `zoom` is 1.5, with the
  /// lengths of every property that has one multiplied by it.
  @Test func scalesEveryPropertyWithALength() throws {
    let tree = try Fixture.everyProperty.styledTree().zoomed()
    let expected = try Fixture.everyPropertyZoomed.styledTree()

    #expect(
      tree.style(of: try #require(tree.root)) == expected.style(of: try #require(expected.root)))
  }
}
