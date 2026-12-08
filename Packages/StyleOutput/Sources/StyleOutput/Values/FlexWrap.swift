/// The computed value of `flex-wrap`: whether a flex container's items go
/// on one line or several, and which way the lines stack. Each raw value
/// is the CSS keyword, which is also the JSON form.
///
/// [CSS Flexible Box Layout 1, section 5.2](https://drafts.csswg.org/css-flexbox-1/#flex-wrap-property)
public enum FlexWrap: String, Sendable, Hashable, Codable, CaseIterable {
  case noWrap = "nowrap"
  case wrap
  case wrapReverse = "wrap-reverse"
}
