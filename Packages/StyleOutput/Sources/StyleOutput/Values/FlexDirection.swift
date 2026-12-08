/// The computed value of `flex-direction`: the main axis of a flex
/// container and which way it runs. Each raw value is the CSS keyword,
/// which is also the JSON form.
///
/// [CSS Flexible Box Layout 1, section 5.1](https://drafts.csswg.org/css-flexbox-1/#flex-direction-property)
public enum FlexDirection: String, Sendable, Hashable, Codable, CaseIterable {
  case column
  case columnReverse = "column-reverse"
  case row
  case rowReverse = "row-reverse"
}
