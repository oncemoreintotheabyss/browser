import Foundation
import StyleOutput
import Testing

/// `offset-path` as `every-property.json` gives it, its initial value, that
/// it does not inherit, and the JSON of each kind of path and basic shape.
@Suite struct OffsetPathTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    let shape = ShapeFunction(
      fillRule: .evenOdd,
      start: BackgroundPosition(horizontal: .zero, vertical: .percentage(percent: 50)),
      commands: [
        .line(end: ShapeEndPoint(Self.point(10, 20), isRelative: true)),
        .horizontalLine(offset: .percentage(percent: 100), isRelative: false),
        .curve(
          end: ShapeEndPoint(Self.point(30, 40)),
          first: ShapeControlPoint(Self.point(1, 2), from: .start),
          second: ShapeControlPoint(Self.point(3, 4), from: .end)),
        .smooth(end: ShapeEndPoint(Self.point(50, 60)), control: nil),
        .close,
        .move(end: ShapeEndPoint(Self.point(5, 5))),
        .verticalLine(offset: .length(pixels: 10), isRelative: true),
        .arc(
          end: ShapeEndPoint(Self.point(70, 80)),
          ellipse: ShapeArcEllipse(
            horizontalRadius: .percentage(percent: 10), isClockwise: true, rotation: 45)),
      ])
    #expect(style.offsetPath == .path(.shape(.shape(shape)), box: .paddingBox))
  }

  @Test func isNoneAtFirstAndDoesNotInherit() {
    var parent = ComputedStyle()
    #expect(parent.offsetPath == .none)

    parent.offsetPath = .path(nil, box: .borderBox)
    #expect(ComputedStyle(inheritingFrom: parent).offsetPath == .none)
  }

  static let written: [(path: OffsetPath, json: String)] = [
    (.none, #""none""#),
    (.path(nil, box: .borderBox), #"{"box":"border-box"}"#),
    (.path(.url("#star"), box: .contentBox), ##"{"box":"content-box","url":"#star"}"##),
    (
      .path(.ray(OffsetRay(degrees: 45, position: point(1, 2))), box: .borderBox),
      #"{"ray":{"contains":false,"degrees":45,"position":[1,2],"size":"closest-side"}}"#
    ),
    (
      .path(.shape(.circle(CircleShape(radius: .lengthPercentage(.zero)))), box: .borderBox),
      #"{"shape":{"circle":{"radius":0}}}"#
    ),
    (
      .path(.shape(.ellipse(EllipseShape(position: point(1, 2)))), box: .borderBox),
      #"{"shape":{"ellipse":{"horizontalRadius":"closest-side","position":[1,2],"#
        + #""verticalRadius":"closest-side"}}}"#
    ),
    (
      .path(
        .shape(.inset(InsetShape(top: .zero, right: .zero, bottom: .zero, left: .zero))),
        box: .borderBox),
      #"{"shape":{"inset":{"bottom":0,"corners":{"bottomLeft":0,"bottomRight":0,"topLeft":0,"#
        + #""topRight":0},"left":0,"right":0,"top":0}}}"#
    ),
    (
      .path(.shape(.polygon(PolygonShape(rounding: 3, vertices: [point(1, 2)]))), box: .borderBox),
      #"{"shape":{"polygon":{"fillRule":"nonzero","rounding":3,"vertices":[[1,2]]}}}"#
    ),
    (
      .path(
        .shape(.path(PathShape(commands: [.move(end: ShapeEndPoint(point(1, 2)))]))),
        box: .borderBox),
      #"{"shape":{"path":{"commands":[{"move":{"end":{"isRelative":false,"point":[1,2]}}}],"#
        + #""fillRule":"nonzero"}}}"#
    ),
  ]

  @Test(arguments: written)
  func writesAndReadsEachKind(path: OffsetPath, json: String) throws {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let encoded = try encoder.encode(path)

    #expect(String(decoding: encoded, as: UTF8.self) == json)
    #expect(try JSONDecoder().decode(OffsetPath.self, from: encoded) == path)
  }

  @Test(arguments: ["{}", #""auto""#, #"{"shape":{}}"#, #"{"box":"margin-box"}"#])
  func refusesWhatIsNotAPath(json: String) {
    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode(OffsetPath.self, from: Data(json.utf8))
    }
  }

  private static func point(_ across: Double, _ down: Double) -> BackgroundPosition {
    BackgroundPosition(horizontal: .length(pixels: across), vertical: .length(pixels: down))
  }
}
