/// The computed value of `writing-mode`. Each raw value is the CSS keyword,
/// which is also the JSON form. Layout only lays out `horizontal-tb` so far;
/// the others are carried as data.
///
/// [CSS Writing Modes 4, section 3.2](https://drafts.csswg.org/css-writing-modes-4/#block-flow)
public enum WritingMode: String, Sendable, Hashable, Codable, CaseIterable {
  case horizontalTopToBottom = "horizontal-tb"
  case sidewaysLeftToRight = "sideways-lr"
  case sidewaysRightToLeft = "sideways-rl"
  case verticalLeftToRight = "vertical-lr"
  case verticalRightToLeft = "vertical-rl"
}
