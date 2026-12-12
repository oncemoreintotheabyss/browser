import StyleOutput

/// `justify-content` or `align-content` on a flex line or container: where
/// the first item (or line) starts and the extra space between each, from
/// the start of the axis, given the free space.
///
/// [CSS Box Alignment 3, section 5.3](https://drafts.csswg.org/css-align-3/#distribution-values):
/// a distribution with no room (negative free space, or one item for
/// `space-between`) falls back to `flex-start` for `space-between` and
/// `center` for the others. `normal` and `stretch` start at the start.
struct ContentPlacement {
  let value: ContentDistribution
  let free: Double
  let count: Int
  /// Whether `value` puts the content at the axis's end.
  let isFlexEnd: Bool

  var offsets: (start: Double, between: Double) {
    guard count > 0 else { return (0, 0) }
    let items = Double(count)
    switch value {
    case .center: return (free / 2, 0)
    case .spaceBetween:
      guard count > 1, free > 0 else { return (0, 0) }
      return (0, free / (items - 1))
    case .spaceAround:
      guard free > 0 else { return (free / 2, 0) }
      return (free / items / 2, free / items)
    case .spaceEvenly:
      guard free > 0 else { return (free / 2, 0) }
      return (free / (items + 1), free / (items + 1))
    default: return (isFlexEnd ? free : 0, 0)
    }
  }

  /// Whether a position keyword is at the axis's end: `flex-end`; `end`
  /// (and `start`) by the writing direction, which a reversed flex
  /// direction or `wrap-reverse` turns against the axis; and `left` and
  /// `right` on a row by where its main start is (they are `start` on a
  /// column).
  static func isFlexEnd(_ value: ContentDistribution, reversed: Bool, axes: FlexAxes) -> Bool {
    switch value {
    case .flexEnd: true
    case .end: !reversed
    case .start: reversed
    case .left: axes.isMainHorizontal ? axes.isMainReversed : reversed
    case .right: axes.isMainHorizontal ? !axes.isMainReversed : reversed
    default: false
    }
  }
}
