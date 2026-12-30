/// `polygon()`.
///
/// [CSS Shapes 1, section 3.1](https://drafts.csswg.org/css-shapes-1/#funcdef-basic-shape-polygon)
///
/// In JSON: `{ "fillRule": "nonzero", "rounding": 0, "vertices": [[x, y], …] }`.
public struct PolygonShape: Sendable, Hashable, Codable {
  public var fillRule: FillRule

  /// The radius in pixels that rounds every vertex, after `round`; 0 when
  /// there is none.
  public var rounding: Double

  /// Each vertex as offsets from the reference box's left and top edges.
  /// The last joins the first.
  public var vertices: [BackgroundPosition]

  public init(fillRule: FillRule = .nonzero, rounding: Double = 0, vertices: [BackgroundPosition]) {
    self.fillRule = fillRule
    self.rounding = rounding
    self.vertices = vertices
  }
}

/// `<'fill-rule'>`: which side of a path is its inside.
///
/// [CSS Fill and Stroke 3, section 2.1](https://drafts.csswg.org/fill-stroke-3/#fill-rule)
public enum FillRule: String, Sendable, Hashable, Codable, CaseIterable {
  case evenOdd = "evenodd"
  case nonzero
}
