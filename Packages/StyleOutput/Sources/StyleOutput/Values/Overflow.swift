/// The computed value of `overflow-x` and `overflow-y`. Each raw value is the
/// CSS keyword, which is also the JSON form.
///
/// [CSS Overflow 3, section 3.1](https://drafts.csswg.org/css-overflow-3/#overflow-control)
public enum Overflow: String, Sendable, Hashable, Codable, CaseIterable {
  case auto
  case clip
  case hidden
  case scroll
  case visible
}
