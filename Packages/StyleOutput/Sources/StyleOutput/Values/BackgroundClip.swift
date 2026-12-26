/// What a background layer is painted within (`background-clip`): one of
/// the boxes, the area the borders paint, the box's text, or the border area
/// and the text together. Each raw value is the CSS value, which is also the
/// JSON form.
///
/// [CSS Backgrounds 4, background-clip](https://drafts.csswg.org/css-backgrounds-4/#background-clip):
/// `<bg-clip> = <visual-box> | border-area || text`.
public enum BackgroundClip: String, Sendable, Hashable, Codable, CaseIterable {
  case borderBox = "border-box"
  case contentBox = "content-box"
  case paddingBox = "padding-box"
  /// The area the box's borders paint: the border box less the padding box,
  /// where a side's `border-style` is not `none` or `hidden`, whatever its
  /// color.
  case borderArea = "border-area"
  /// The glyphs of the box's text and its in-flow descendants' text.
  case text
  /// The border area and the text together.
  case borderAreaText = "border-area text"

  /// The box this clips to, for the values that are one; nil for `text` and
  /// `border-area`, which clip to shapes inside the border box.
  public var box: BackgroundBox? {
    switch self {
    case .borderBox: .borderBox
    case .contentBox: .contentBox
    case .paddingBox: .paddingBox
    case .borderArea, .text, .borderAreaText: nil
    }
  }
}
