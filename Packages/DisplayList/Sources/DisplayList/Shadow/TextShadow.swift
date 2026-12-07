/// The shadow a run of glyphs casts: their shape moved by `offset`,
/// blurred by `blur` (CSS's blur radius, as in ``BoxShadow``), filled with
/// `color`. The glyphs themselves are not drawn.
public struct TextShadow: Sendable, Hashable, Codable {
  public var offset: Point
  public var blur: Double
  public var color: Color

  public init(offset: Point, blur: Double, color: Color) {
    self.offset = offset
    self.blur = blur
    self.color = color
  }
}
