/// The keyword of an `ItemAlignment`: a `<self-position>`, a baseline, or
/// one of `auto`, `normal`, `stretch`, `left`, and `right`. `baseline` is
/// the first baseline, and `last baseline` the last (section 4.2).
/// `flex-start` and `flex-end` are legacy aliases of `flow-start` and
/// `flow-end` and compute to them. Each raw value is the CSS keyword.
///
/// [CSS Box Alignment 3, section 6](https://drafts.csswg.org/css-align-3/#self-alignment)
public enum ItemAlignmentKeyword: String, Sendable, Hashable, Codable, CaseIterable {
  case auto
  case baseline
  case center
  case end
  case flowEnd = "flow-end"
  case flowStart = "flow-start"
  case lastBaseline = "last baseline"
  case left
  case normal
  case right
  case selfEnd = "self-end"
  case selfStart = "self-start"
  case start
  case stretch

  /// Whether `safe` or `unsafe` may come before it: the positions and
  /// `normal`.
  public var takesOverflowAlignment: Bool {
    switch self {
    case .auto, .baseline, .lastBaseline, .stretch: false
    default: true
    }
  }

  /// Whether `legacy` may come with it: `left`, `right`, and `center`.
  public var takesLegacy: Bool {
    switch self {
    case .center, .left, .right: true
    default: false
    }
  }
}
