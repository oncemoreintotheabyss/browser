/// The computed value of `float`. Named for what it says, the side a box
/// floats to, because `Float` is taken. Each raw value is the CSS keyword,
/// which is also the JSON form. The flow-relative `inline-start` and
/// `inline-end` stay as they are: they become a physical side only against
/// the containing block's `direction`, in layout.
///
/// [CSS 2, section 9.5.1](https://drafts.csswg.org/css2/#float-position),
/// [CSS Logical Properties 1, section 2.1](https://drafts.csswg.org/css-logical-1/#float-clear)
public enum FloatSide: String, Sendable, Hashable, Codable, CaseIterable {
  case inlineEnd = "inline-end"
  case inlineStart = "inline-start"
  case left
  case none
  case right
}
