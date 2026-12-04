/// The computed value of `text-wrap-mode`, one of the two longhands that
/// `white-space` sets. Each raw value is the CSS keyword, which is also the
/// JSON form.
///
/// [CSS Text 4, section 6.1](https://drafts.csswg.org/css-text-4/#text-wrap-mode)
public enum TextWrapMode: String, Sendable, Hashable, Codable, CaseIterable {
  case noWrap = "nowrap"
  case wrap
}
