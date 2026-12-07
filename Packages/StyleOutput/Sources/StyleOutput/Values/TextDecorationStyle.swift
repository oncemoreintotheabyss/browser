/// The computed value of `text-decoration-style`. Each raw value is the CSS
/// keyword, which is also the JSON form.
///
/// [CSS Text Decoration 3, section 2.3](https://drafts.csswg.org/css-text-decor-3/#text-decoration-style-property)
public enum TextDecorationStyle: String, Sendable, Hashable, Codable, CaseIterable {
  case dashed
  case dotted
  case double
  case solid
  case wavy
}
