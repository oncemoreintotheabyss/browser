/// The computed value of `text-align`. `match-parent` computes to one of
/// these, so it is not a case. Each raw value is the CSS keyword, which is
/// also the JSON form.
///
/// [CSS Text 3, section 6.1](https://drafts.csswg.org/css-text-3/#text-align-property)
public enum TextAlign: String, Sendable, Hashable, Codable, CaseIterable {
  case center
  case end
  case justify
  case left
  case right
  case start
}
