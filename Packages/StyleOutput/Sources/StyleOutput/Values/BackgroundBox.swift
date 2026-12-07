/// A box a background is positioned in (`background-origin`) or painted
/// within (`background-clip`). Each raw value is the CSS keyword, which is
/// also the JSON form.
///
/// [CSS Backgrounds 3, sections 2.7 and 2.8](https://drafts.csswg.org/css-backgrounds-3/#background-origin)
public enum BackgroundBox: String, Sendable, Hashable, Codable, CaseIterable {
  case borderBox = "border-box"
  case contentBox = "content-box"
  case paddingBox = "padding-box"
}
