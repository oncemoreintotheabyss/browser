/// The computed value of `white-space-collapse`, one of the two longhands
/// that `white-space` sets. Each raw value is the CSS keyword, which is also
/// the JSON form.
///
/// `white-space: normal` is `collapse` with `text-wrap-mode: wrap`; `pre` is
/// `preserve` with `nowrap`; `pre-wrap` is `preserve` with `wrap`; `pre-line`
/// is `preserve-breaks` with `wrap`; `nowrap` is `collapse` with `nowrap`.
///
/// [CSS Text 4, section 3.1](https://drafts.csswg.org/css-text-4/#white-space-collapsing)
public enum WhiteSpaceCollapse: String, Sendable, Hashable, Codable, CaseIterable {
  case breakSpaces = "break-spaces"
  case collapse
  case preserve
  case preserveBreaks = "preserve-breaks"
  case preserveSpaces = "preserve-spaces"
}
