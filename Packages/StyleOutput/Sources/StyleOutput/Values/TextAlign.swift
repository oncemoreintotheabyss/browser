/// The computed value of `text-align`. `match-parent` computes to one of
/// these, so it is not a case. Each raw value is the CSS keyword, which is
/// also the JSON form.
///
/// [CSS Text 3, section 6.1](https://drafts.csswg.org/css-text-3/#text-align-property)
///
/// The `-webkit-` values are not in the specification. They align the lines
/// as the value without the prefix does, and the blocks inside too: HTML's
/// [align descendants](https://html.spec.whatwg.org/multipage/rendering.html#align-descendants),
/// which `center` and `align` attributes ask for.
public enum TextAlign: String, Sendable, Hashable, Codable, CaseIterable {
  case blocksCenter = "-webkit-center"
  case blocksLeft = "-webkit-left"
  case blocksRight = "-webkit-right"
  case center
  case end
  case justify
  case left
  case right
  case start
}
