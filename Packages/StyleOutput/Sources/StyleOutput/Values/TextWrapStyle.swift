/// The computed value of `text-wrap-style`, the longhand of `text-wrap` that says how lines
/// that wrap are balanced. Each raw value is the CSS keyword, which is also the JSON form.
/// Nothing lays it out yet: every value wraps as `auto`.
///
/// [CSS Text 4, `text-wrap-style`](https://drafts.csswg.org/css-text-4/#text-wrap-style)
public enum TextWrapStyle: String, Sendable, Hashable, Codable, CaseIterable {
  case auto
  case avoidOrphans = "avoid-orphans"
  case balance
  case pretty
  case stable
}
