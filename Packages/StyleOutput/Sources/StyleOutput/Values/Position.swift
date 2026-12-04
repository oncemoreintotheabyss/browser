/// The computed value of `position`. Each raw value is the CSS keyword, which
/// is also the JSON form.
///
/// [CSS Positioned Layout 3, section 2](https://drafts.csswg.org/css-position-3/#position-property)
public enum Position: String, Sendable, Hashable, Codable, CaseIterable {
  case absolute
  case fixed
  case relative
  case `static`
  case sticky
}
