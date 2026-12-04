/// One side of a ``Border``.
public struct BorderEdge: Sendable, Hashable, Codable {
  /// A side that draws nothing.
  public static let none = Self(width: 0, color: .transparent)

  /// The thickness of the side in CSS pixels. Zero draws nothing.
  public var width: Double

  /// The color of the side.
  public var color: Color

  /// The line style of the side.
  public var style: BorderStyle

  /// Creates a side. Solid unless said otherwise.
  public init(width: Double, color: Color, style: BorderStyle = .solid) {
    self.width = width
    self.color = color
    self.style = style
  }
}
