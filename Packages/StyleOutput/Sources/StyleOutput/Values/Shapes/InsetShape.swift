/// `inset()`, `rect()`, and `xywh()`: a rectangle by how far each side is
/// inside the reference box, with rounded corners.
///
/// [CSS Shapes 1, section 3.1](https://drafts.csswg.org/css-shapes-1/#funcdef-basic-shape-inset)
///
/// In JSON: every member by its name.
public struct InsetShape: Sendable, Hashable, Codable {
  public var top: LengthPercentage
  public var right: LengthPercentage
  public var bottom: LengthPercentage
  public var left: LengthPercentage
  public var corners: Corners

  /// The radii after `round`, each corner as a `border-*-radius`; all zero
  /// when there is none.
  public struct Corners: Sendable, Hashable, Codable {
    public var topLeft: CornerRadius
    public var topRight: CornerRadius
    public var bottomRight: CornerRadius
    public var bottomLeft: CornerRadius

    public static let square = Self(
      topLeft: .zero, topRight: .zero, bottomRight: .zero, bottomLeft: .zero)

    public init(
      topLeft: CornerRadius, topRight: CornerRadius, bottomRight: CornerRadius,
      bottomLeft: CornerRadius
    ) {
      self.topLeft = topLeft
      self.topRight = topRight
      self.bottomRight = bottomRight
      self.bottomLeft = bottomLeft
    }
  }

  public init(
    top: LengthPercentage, right: LengthPercentage, bottom: LengthPercentage,
    left: LengthPercentage, corners: Corners = .square
  ) {
    self.top = top
    self.right = right
    self.bottom = bottom
    self.left = left
    self.corners = corners
  }
}
