/// The computed value of `list-style-position`: where a list item's marker
/// box goes. Each raw value is the CSS keyword, which is also the JSON form.
///
/// [CSS Lists 3, section 3.2](https://drafts.csswg.org/css-lists-3/#list-style-position-property)
public enum ListStylePosition: String, Sendable, Hashable, Codable, CaseIterable {
  /// The marker is the first inline box of the list item's content.
  case inside
  /// The marker is outside the principal box, before its first line.
  case outside
}
