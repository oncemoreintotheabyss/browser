import DisplayList
import StyleOutput

/// One straight stretch of a table's collapsed borders, centered on the line
/// between its slots.
///
/// [CSS 2, section 17.6.2](https://drafts.csswg.org/css2/#collapsing-borders)
public struct CollapsedBorderPiece: Sendable, Hashable, Codable {
  /// Which way the piece runs.
  public enum Axis: String, Sendable, Hashable, Codable {
    case horizontal
    case vertical
  }

  public var axis: Axis

  /// What the piece covers, relative to the top-left corner of the table's
  /// own `borderBox`.
  public var rectangle: Rectangle

  public var style: LineStyle
  public var color: AbsoluteColor

  /// Creates a piece.
  public init(axis: Axis, rectangle: Rectangle, style: LineStyle, color: AbsoluteColor) {
    self.axis = axis
    self.rectangle = rectangle
    self.style = style
    self.color = color
  }
}
