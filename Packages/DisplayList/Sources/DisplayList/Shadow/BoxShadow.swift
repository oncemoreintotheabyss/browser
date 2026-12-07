/// A CSS box's shadow: the shadow alone, not the box.
///
/// An outer shadow (`isInset` false) is cast by `box` grown by `spread`
/// (its corner radii grown with it), moved by `offset`, blurred by `blur`,
/// and drawn only outside `box`. An inner shadow is cast inside `box` by
/// everything outside `box` shrunk by `spread`, moved by `offset`, and
/// drawn only inside `box`. `box` is the border box for an outer shadow
/// and the padding box for an inner one.
///
/// `blur` is CSS's blur radius: the shadow's edge fades over about twice
/// its length, a Gaussian blur with a standard deviation of half of it.
public struct BoxShadow: Sendable, Hashable, Codable {
  public var box: RoundedRectangle
  public var offset: Point
  public var blur: Double
  public var spread: Double
  public var color: Color
  public var isInset: Bool

  public init(
    box: RoundedRectangle,
    offset: Point,
    blur: Double,
    spread: Double,
    color: Color,
    isInset: Bool
  ) {
    self.box = box
    self.offset = offset
    self.blur = blur
    self.spread = spread
    self.color = color
    self.isInset = isInset
  }
}
