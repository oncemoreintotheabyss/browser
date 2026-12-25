/// The keyword of a `ContentDistribution`: a `<content-distribution>`, a
/// `<content-position>`, a baseline, `normal`, or `left` and `right`.
/// `baseline` is the first baseline, and `last baseline` the last
/// (section 4.2). `flex-start` and `flex-end` are legacy aliases of
/// `flow-start` and `flow-end` and compute to them. Each raw value is the
/// CSS keyword.
///
/// [CSS Box Alignment 3, section 5](https://drafts.csswg.org/css-align-3/#content-distribution)
public enum ContentDistributionKeyword: String, Sendable, Hashable, Codable, CaseIterable {
  case baseline
  case center
  case end
  case flowEnd = "flow-end"
  case flowStart = "flow-start"
  case lastBaseline = "last baseline"
  case left
  case normal
  case right
  case spaceAround = "space-around"
  case spaceBetween = "space-between"
  case spaceEvenly = "space-evenly"
  case start
  case stretch

  /// Whether `safe` or `unsafe` may come before it: the positions.
  public var takesOverflowAlignment: Bool {
    switch self {
    case .center, .end, .flowEnd, .flowStart, .left, .right, .start: true
    default: false
    }
  }
}
