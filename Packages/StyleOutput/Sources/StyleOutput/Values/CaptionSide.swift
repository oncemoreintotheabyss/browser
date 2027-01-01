/// The computed value of `caption-side`: where a table's caption goes. Each
/// raw value is the CSS keyword, which is also the JSON form.
///
/// [CSS Tables 3, `caption-side`](https://drafts.csswg.org/css-tables-3/#caption-side-property)
public enum CaptionSide: String, Sendable, Hashable, Codable, CaseIterable {
  /// Below the table's grid.
  case bottom
  /// Above the table's grid.
  case top
}
