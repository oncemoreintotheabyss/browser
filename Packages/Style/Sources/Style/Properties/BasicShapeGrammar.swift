import CSSParser
import StyleOutput

/// `<basic-shape>`: `inset()`, `rect()`, `xywh()`, `circle()`, `ellipse()`,
/// `polygon()`, `path()`, and `shape()`, read into `StyleOutput`'s
/// `BasicShape`, from [CSS Shapes 1](https://drafts.csswg.org/css-shapes-1/#basic-shape-functions).
struct BasicShapeGrammar {
  let lengths: ShapeLengths

  /// Consumes the next component value when it is a basic shape.
  func shape(_ cursor: inout ValueCursor) -> BasicShape? {
    guard case .function(let function) = cursor.next else { return nil }
    var arguments = ValueCursor(function.value)
    let shape: BasicShape?
    switch function.name.lowercased() {
    case "circle": shape = circle(&arguments).map(BasicShape.circle)
    case "ellipse": shape = ellipse(&arguments).map(BasicShape.ellipse)
    case "inset", "rect", "xywh":
      let grammar = InsetShapeGrammar(lengths: lengths)
      shape = grammar.shape(named: function.name.lowercased(), &arguments).map(BasicShape.inset)
    case "path": shape = path(&arguments).map(BasicShape.path)
    case "polygon": shape = polygon(&arguments).map(BasicShape.polygon)
    case "shape":
      shape = ShapeFunctionGrammar(lengths: lengths).shape(&arguments).map(BasicShape.shape)
    default: shape = nil
    }
    guard let shape, arguments.isAtEnd else { return nil }
    _ = cursor.consume()
    return shape
  }

  /// `circle( <shape-radius>? [ at <position> ]? )`: one radius at most.
  private func circle(_ cursor: inout ValueCursor) -> CircleShape? {
    let radius = shapeRadius(&cursor) ?? .extent(.closestSide)
    guard cursor.isAtEnd else {
      return center(&cursor).map { CircleShape(radius: radius, position: $0) }
    }
    return CircleShape(radius: radius)
  }

  /// `ellipse( <shape-radius>{2}? [ at <position> ]? )`: two radii or none.
  private func ellipse(_ cursor: inout ValueCursor) -> EllipseShape? {
    var ellipse = EllipseShape()
    if let horizontal = shapeRadius(&cursor) {
      guard let vertical = shapeRadius(&cursor) else { return nil }
      ellipse.horizontalRadius = horizontal
      ellipse.verticalRadius = vertical
    }
    guard !cursor.isAtEnd else { return ellipse }
    guard let position = center(&cursor) else { return nil }
    ellipse.position = position
    return ellipse
  }

  /// `<length-percentage [0,∞]> | <radial-extent>`.
  private func shapeRadius(_ cursor: inout ValueCursor) -> ShapeRadius? {
    if let extent = cursor.nextKeyword.flatMap(RadialExtent.init) {
      _ = cursor.consume()
      return .extent(extent)
    }
    return lengths.nonNegativeLengthPercentage(&cursor).map(ShapeRadius.lengthPercentage)
  }

  /// `at <position>`.
  private func center(_ cursor: inout ValueCursor) -> BackgroundPosition? {
    cursor.consumeKeyword("at") ? lengths.position(&cursor) : nil
  }

  /// `polygon( <'fill-rule'>? [ round <length> ]? , [ <length-percentage> <length-percentage> ]# )`.
  private func polygon(_ cursor: inout ValueCursor) -> PolygonShape? {
    let fillRule = Self.fillRule(&cursor)
    var rounding: Double?
    if cursor.consumeKeyword("round") {
      guard let radius = lengths.nonNegativeLength(&cursor) else { return nil }
      rounding = radius
    }
    if fillRule != nil || rounding != nil, !cursor.consumeComma() { return nil }
    var vertices: [BackgroundPosition] = []
    repeat {
      guard let vertex = lengths.coordinatePair(&cursor) else { return nil }
      vertices.append(vertex)
    } while cursor.consumeComma()
    return PolygonShape(
      fillRule: fillRule ?? .nonzero, rounding: rounding ?? 0, vertices: vertices)
  }

  /// `path( <'fill-rule'>? , <string> )`, the string SVG path data.
  private func path(_ cursor: inout ValueCursor) -> PathShape? {
    let fillRule = Self.fillRule(&cursor)
    if fillRule != nil, !cursor.consumeComma() { return nil }
    guard case .string(let data) = cursor.consume()?.tokenKind else { return nil }
    return SVGPathDataGrammar.commands(data)
      .map { PathShape(fillRule: fillRule ?? .nonzero, commands: $0) }
  }

  /// `nonzero | evenodd`.
  static func fillRule(_ cursor: inout ValueCursor) -> FillRule? {
    guard let fillRule = cursor.nextKeyword.flatMap(FillRule.init) else { return nil }
    _ = cursor.consume()
    return fillRule
  }
}
