import StyleOutput

/// A computed basic shape as CSS text: [CSS Shapes 1, section
/// 3.4](https://drafts.csswg.org/css-shapes-1/#basic-shape-serialization):
/// "serialize as per their individual grammars, in the order the grammars
/// are written in, […] and omitted when possible without changing the
/// meaning."
enum BasicShapeSerialization {
  static func text(of shape: BasicShape) -> String {
    switch shape {
    case .circle(let circle): self.circle(circle)
    case .ellipse(let ellipse): self.ellipse(ellipse)
    case .inset(let inset): self.inset(inset)
    case .path(let path):
      "path(\(fillRule(path.fillRule, separator: ", "))"
        + "\"\(PathDataSerialization.text(of: path.commands))\")"
    case .polygon(let polygon): self.polygon(polygon)
    case .shape(let shape): ShapeFunctionSerialization.text(of: shape)
    }
  }

  /// The fill rule and `separator` after it, or nothing for `nonzero`.
  static func fillRule(_ rule: FillRule, separator: String) -> String {
    rule == .nonzero ? "" : rule.rawValue + separator
  }

  static func position(_ position: BackgroundPosition) -> String {
    ComputedValueSerialization.lengthPercentage(position.horizontal) + " "
      + ComputedValueSerialization.lengthPercentage(position.vertical)
  }

  private static func circle(_ circle: CircleShape) -> String {
    let radius = circle.radius == .extent(.closestSide) ? nil : self.radius(circle.radius)
    return "circle(\(joined([radius, center(circle.position)])))"
  }

  private static func ellipse(_ ellipse: EllipseShape) -> String {
    let radii = [ellipse.horizontalRadius, ellipse.verticalRadius]
    let isDefault = radii.allSatisfy { $0 == .extent(.closestSide) }
    let written = isDefault ? nil : radii.map(radius).joined(separator: " ")
    return "ellipse(\(joined([written, center(ellipse.position)])))"
  }

  private static func inset(_ inset: InsetShape) -> String {
    let sides = [inset.top, inset.right, inset.bottom, inset.left]
      .map(ComputedValueSerialization.lengthPercentage)
    let text = BoxShorthandSerialization.shortestSides(sides)
    guard inset.corners != .square else { return "inset(\(text))" }
    return "inset(\(text) round \(borderRadius(inset.corners)))"
  }

  private static func borderRadius(_ corners: InsetShape.Corners) -> String {
    let radii = [corners.topLeft, corners.topRight, corners.bottomRight, corners.bottomLeft]
    let horizontal = BoxShorthandSerialization.shortestSides(
      radii.map { ComputedValueSerialization.lengthPercentage($0.horizontal) })
    let vertical = BoxShorthandSerialization.shortestSides(
      radii.map { ComputedValueSerialization.lengthPercentage($0.vertical) })
    return horizontal == vertical ? horizontal : "\(horizontal) / \(vertical)"
  }

  private static func polygon(_ polygon: PolygonShape) -> String {
    let rounding =
      polygon.rounding == 0 ? nil : "round " + ComputedValueSerialization.pixels(polygon.rounding)
    let fillRule = polygon.fillRule == .nonzero ? nil : polygon.fillRule.rawValue
    let prelude = joined([fillRule, rounding])
    let vertices = polygon.vertices.map(position)
    return "polygon(\(((prelude.isEmpty ? [] : [prelude]) + vertices).joined(separator: ", ")))"
  }

  private static func radius(_ radius: ShapeRadius) -> String {
    switch radius {
    case .extent(let extent): extent.rawValue
    case .lengthPercentage(let value): ComputedValueSerialization.lengthPercentage(value)
    }
  }

  private static func center(_ position: BackgroundPosition?) -> String? {
    position.map { "at " + self.position($0) }
  }

  private static func joined(_ parts: [String?]) -> String {
    parts.compactMap(\.self).joined(separator: " ")
  }
}
