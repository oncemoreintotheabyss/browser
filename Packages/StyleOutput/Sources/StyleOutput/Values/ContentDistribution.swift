/// The computed value of `justify-content` and `align-content`: how a
/// container distributes the space its content leaves. One type for both;
/// Style accepts for each only the keywords its grammar has. Each raw
/// value is the CSS keyword, which is also the JSON form.
///
/// [CSS Box Alignment 3, section 5](https://drafts.csswg.org/css-align-3/#content-distribution)
public enum ContentDistribution: String, Sendable, Hashable, Codable, CaseIterable {
  case center
  case end
  case flexEnd = "flex-end"
  case flexStart = "flex-start"
  case left
  case normal
  case right
  case spaceAround = "space-around"
  case spaceBetween = "space-between"
  case spaceEvenly = "space-evenly"
  case start
  case stretch
}
