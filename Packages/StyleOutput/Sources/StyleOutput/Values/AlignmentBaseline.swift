/// The computed value of `alignment-baseline`: which baseline of a box is
/// aligned with the matching baseline of its parent. Each raw value is the
/// CSS keyword, which is also the JSON form.
///
/// [CSS Inline 3](https://drafts.csswg.org/css-inline-3/#alignment-baseline-property)
public enum AlignmentBaseline: String, Sendable, Hashable, Codable, CaseIterable {
  case alphabetic
  case baseline
  case central
  case hanging
  case ideographic
  case mathematical
  case middle
  case textBottom = "text-bottom"
  case textTop = "text-top"
}
