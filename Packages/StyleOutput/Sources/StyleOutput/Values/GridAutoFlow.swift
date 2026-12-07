/// The computed value of `grid-auto-flow`: whether auto-placed items fill
/// rows or columns, and whether they go back to fill holes. Each raw value
/// is the CSS value, which is also the JSON form.
///
/// [CSS Grid Layout 2, section 7.7](https://drafts.csswg.org/css-grid-2/#grid-auto-flow-property)
public enum GridAutoFlow: String, Sendable, Hashable, Codable, CaseIterable {
  case column
  case columnDense = "column dense"
  case row
  case rowDense = "row dense"
}
