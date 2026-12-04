/// The computed value of `box-sizing`. Each raw value is the CSS keyword,
/// which is also the JSON form.
///
/// [CSS Box Sizing 3, section 3.3](https://drafts.csswg.org/css-sizing-3/#box-sizing)
public enum BoxSizing: String, Sendable, Hashable, Codable, CaseIterable {
  case borderBox = "border-box"
  case contentBox = "content-box"
}
