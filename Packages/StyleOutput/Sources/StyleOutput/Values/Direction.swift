/// The computed value of `direction`. Each raw value is the CSS keyword,
/// which is also the JSON form.
///
/// [CSS Writing Modes 4, section 2.1](https://drafts.csswg.org/css-writing-modes-4/#direction)
public enum Direction: String, Sendable, Hashable, Codable, CaseIterable {
  case leftToRight = "ltr"
  case rightToLeft = "rtl"
}
