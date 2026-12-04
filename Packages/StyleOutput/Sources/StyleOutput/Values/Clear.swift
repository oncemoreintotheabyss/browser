/// The computed value of `clear`. Each raw value is the CSS keyword, which is
/// also the JSON form. The flow-relative `inline-start` and `inline-end` are
/// not covered yet.
///
/// [CSS 2, section 9.5.2](https://drafts.csswg.org/css2/#flow-control)
public enum Clear: String, Sendable, Hashable, Codable, CaseIterable {
  case both
  case left
  case none
  case right
}
