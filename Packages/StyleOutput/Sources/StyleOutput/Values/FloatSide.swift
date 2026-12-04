/// The computed value of `float`. Named for what it says, the side a box
/// floats to, because `Float` is taken. Each raw value is the CSS keyword,
/// which is also the JSON form. The flow-relative `inline-start` and
/// `inline-end` are not covered yet.
///
/// [CSS 2, section 9.5.1](https://drafts.csswg.org/css2/#float-position)
public enum FloatSide: String, Sendable, Hashable, Codable, CaseIterable {
  case left
  case none
  case right
}
