/// The computed value of `align-items` and `align-self`: where an item
/// goes on its container's cross axis. `auto` is only `align-self`'s; it
/// takes the parent's `align-items`. `baseline` is the first baseline, and
/// `last baseline` the last (section 4.2).
/// Each raw value is the CSS keyword, which is also the JSON form.
///
/// [CSS Box Alignment 3, section 6](https://drafts.csswg.org/css-align-3/#self-alignment)
public enum ItemAlignment: String, Sendable, Hashable, Codable, CaseIterable {
  case auto
  case baseline
  case center
  case end
  case flexEnd = "flex-end"
  case flexStart = "flex-start"
  case lastBaseline = "last baseline"
  case normal
  case selfEnd = "self-end"
  case selfStart = "self-start"
  case start
  case stretch
}
