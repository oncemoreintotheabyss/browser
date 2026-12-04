/// The computed value of a `border-*-style` property, CSS's `<line-style>`.
/// Each raw value is the CSS keyword, which is also the JSON form.
///
/// [CSS Backgrounds and Borders 3, section 3.2](https://drafts.csswg.org/css-backgrounds-3/#border-style)
public enum LineStyle: String, Sendable, Hashable, Codable, CaseIterable {
  case dashed
  case dotted
  case double
  case groove
  case hidden
  case inset
  case none
  case outset
  case ridge
  case solid
}
