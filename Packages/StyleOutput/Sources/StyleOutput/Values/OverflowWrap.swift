/// The computed value of `overflow-wrap`. Each raw value is the CSS keyword,
/// which is also the JSON form.
///
/// [CSS Text 3, section 5.5](https://drafts.csswg.org/css-text-3/#overflow-wrap-property)
public enum OverflowWrap: String, Sendable, Hashable, Codable, CaseIterable {
  case anywhere
  case breakWord = "break-word"
  case normal
}
