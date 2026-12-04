/// The border of one CSS box: its outer edge and its four sides.
///
/// ``outline`` is the border box, with the box's `border-radius`. Each side
/// is drawn inward from it by that side's width, so the inner edge of the
/// border is the padding box. Where two sides meet, the corner is split
/// along the line from the outer corner to the inner corner, as CSS
/// describes. Sides can differ in width, color, and style.
public struct Border: Sendable, Hashable, Codable {
  /// The outer edge of the border: the border box and its corner radii.
  public var outline: RoundedRectangle

  /// The top side.
  public var top: BorderEdge

  /// The right side.
  public var right: BorderEdge

  /// The bottom side.
  public var bottom: BorderEdge

  /// The left side.
  public var left: BorderEdge

  /// Creates a border from its outer edge and its sides, in CSS order.
  public init(
    outline: RoundedRectangle,
    top: BorderEdge,
    right: BorderEdge,
    bottom: BorderEdge,
    left: BorderEdge
  ) {
    self.outline = outline
    self.top = top
    self.right = right
    self.bottom = bottom
    self.left = left
  }

  /// Creates a border whose four sides are the same.
  public init(outline: RoundedRectangle, edge: BorderEdge) {
    self.init(outline: outline, top: edge, right: edge, bottom: edge, left: edge)
  }
}
