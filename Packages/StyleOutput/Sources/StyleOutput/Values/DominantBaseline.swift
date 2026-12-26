/// The computed value of `dominant-baseline`: the baseline a box's
/// children align to, by default. Each raw value is the CSS keyword, which
/// is also the JSON form. Nothing lays out by it yet.
///
/// [CSS Inline 3](https://drafts.csswg.org/css-inline-3/#dominant-baseline-property)
public enum DominantBaseline: String, Sendable, Hashable, Codable, CaseIterable {
  case alphabetic
  case auto
  case central
  case hanging
  case ideographic
  case mathematical
  case middle
  case textBottom = "text-bottom"
  case textTop = "text-top"
}
