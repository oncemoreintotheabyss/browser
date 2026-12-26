import StyleOutput

/// `justify-content` or `align-content` on a flex line or container: where
/// the first item (or line) starts and the extra space between each, from
/// the start of the axis, given the free space.
///
/// [CSS Box Alignment 3, section 5.3](https://drafts.csswg.org/css-align-3/#distribution-values):
/// a distribution with no room (negative free space, or one item for
/// `space-between`) falls back to `flex-start` for `space-between` and
/// `safe center` for the others, which is the start when the content
/// overflows. `normal` and `stretch` start at the start.
struct ContentPlacement {
  let value: ContentDistribution
  let free: Double
  let count: Int
  /// Whether `value` puts the content at the axis's end.
  let isFlexEnd: Bool

  var offsets: (start: Double, between: Double) {
    guard count > 0 else { return (0, 0) }
    let items = Double(count)
    switch value.keyword {
    case .center: return (free / 2, 0)
    case .spaceBetween:
      guard count > 1, free > 0 else { return (0, 0) }
      return (0, free / (items - 1))
    case .spaceAround:
      guard free > 0 else { return (0, 0) }
      return (free / items / 2, free / items)
    case .spaceEvenly:
      guard free > 0 else { return (0, 0) }
      return (free / (items + 1), free / (items + 1))
    default: return (isFlexEnd ? free : 0, 0)
    }
  }

  /// Whether a position keyword is at the axis's end: `flow-end` (and
  /// `flex-end`, which computes to it); `end` (and `start`, and `last
  /// baseline`, whose fallback is `safe end`) by the writing direction,
  /// which a reversed flex direction or `wrap-reverse` turns against the
  /// axis; and `left` and `right` on a horizontal main axis by which side
  /// its main start is on, on a vertical inline one by whether its main
  /// start is line-left, and as `start` otherwise.
  static func isFlexEnd(_ value: ContentDistribution, reversed: Bool, axes: FlexAxes) -> Bool {
    switch value.keyword {
    case .flowEnd: true
    case .end, .lastBaseline: !reversed
    case .start: reversed
    case .left: isLeftAtMainEnd(axes) ?? reversed
    case .right: isLeftAtMainEnd(axes).map { !$0 } ?? reversed
    default: false
    }
  }

  /// Whether `left` is at the main end: the physical left on a horizontal
  /// main axis, line-left on a vertical inline one, and nil on a vertical
  /// block axis, where `left` and `right` are `start`.
  private static func isLeftAtMainEnd(_ axes: FlexAxes) -> Bool? {
    if axes.isMainHorizontal { return axes.isMainReversed }
    return axes.isMainInline ? !axes.isLineLeftAtMainStart : nil
  }
}

extension ContentPlacement {
  /// The placement of `value` on an axis that `reversed` turns against the writing direction,
  /// `safe` content that overflows (negative free space) going to the `start` instead
  /// ([CSS Box Alignment 3, section 4.4](https://drafts.csswg.org/css-align-3/#overflow-values)).
  init(value: ContentDistribution, free: Double, count: Int, reversed: Bool, axes: FlexAxes) {
    let isOverflowingSafely = value.overflow == .safe && free < 0
    let applied = isOverflowingSafely ? ContentDistribution(.start) : value
    self.init(
      value: applied, free: free, count: count,
      isFlexEnd: Self.isFlexEnd(applied, reversed: reversed, axes: axes))
  }
}
