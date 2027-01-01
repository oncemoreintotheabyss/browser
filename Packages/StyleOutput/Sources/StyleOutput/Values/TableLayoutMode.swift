/// The computed value of `table-layout`: how a table's columns get their
/// widths. Each raw value is the CSS keyword, which is also the JSON form.
///
/// [CSS Tables 3, `table-layout`](https://drafts.csswg.org/css-tables-3/#table-layout-property)
public enum TableLayoutMode: String, Sendable, Hashable, Codable, CaseIterable {
  /// From what every cell holds.
  case auto
  /// From the columns and the first row only, when the table has a width.
  case fixed
}
