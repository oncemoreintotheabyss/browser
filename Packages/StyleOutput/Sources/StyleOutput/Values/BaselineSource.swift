/// The computed value of `baseline-source`: which baseline of an
/// inline-level box with more than one line is its baseline. Each raw value
/// is the CSS keyword, which is also the JSON form. Nothing lays out by it
/// yet.
///
/// [CSS Inline 3](https://drafts.csswg.org/css-inline-3/#baseline-source)
public enum BaselineSource: String, Sendable, Hashable, Codable, CaseIterable {
  case auto
  case first
  case last
}
