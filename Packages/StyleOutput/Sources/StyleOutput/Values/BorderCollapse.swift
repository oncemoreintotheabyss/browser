/// The computed value of `border-collapse`: whether the cells of a table
/// have borders of their own. Each raw value is the CSS keyword, which is
/// also the JSON form.
///
/// [CSS Tables 3, `border-collapse`](https://drafts.csswg.org/css-tables-3/#border-collapse-property)
public enum BorderCollapse: String, Sendable, Hashable, Codable, CaseIterable {
  /// Adjacent cells share one border.
  case collapse
  /// Each cell has its own borders, `border-spacing` apart.
  case separate
}
