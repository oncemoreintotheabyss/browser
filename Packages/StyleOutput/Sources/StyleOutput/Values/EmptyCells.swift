/// The computed value of `empty-cells`: whether a cell with nothing in it
/// draws its borders and background. Each raw value is the CSS keyword,
/// which is also the JSON form.
///
/// [CSS Tables 3, `empty-cells`](https://drafts.csswg.org/css-tables-3/#empty-cells-property)
public enum EmptyCells: String, Sendable, Hashable, Codable, CaseIterable {
  case hide
  case show
}
