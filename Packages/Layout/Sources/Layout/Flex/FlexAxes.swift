import StyleOutput

/// A flex container's axes: which physical axis is main, and which way
/// items and lines run.
///
/// [CSS Flexible Box Layout 1, sections 2 and 5](https://drafts.csswg.org/css-flexbox-1/#box-model)
/// Only `horizontal-tb` is laid out, so `row` is horizontal and `column`
/// vertical; `direction: rtl` reverses the inline axis.
struct FlexAxes: Hashable, Sendable {
  /// Whether the main axis is horizontal (`row`, `row-reverse`).
  var isMainHorizontal: Bool
  /// Whether items run from the main end: `row-reverse`, `column-reverse`,
  /// and a row in a right-to-left container.
  var isMainReversed: Bool
  /// Whether lines stack from the cross end: `wrap-reverse`, or, for a
  /// column, a right-to-left container.
  var isCrossReversed: Bool
  /// Whether items may wrap onto more lines.
  var isMultiLine: Bool

  init(container style: ComputedStyle) {
    let isRightToLeft = style.direction == .rightToLeft
    switch style.flexDirection {
    case .row: (isMainHorizontal, isMainReversed) = (true, isRightToLeft)
    case .rowReverse: (isMainHorizontal, isMainReversed) = (true, !isRightToLeft)
    case .column: (isMainHorizontal, isMainReversed) = (false, false)
    case .columnReverse: (isMainHorizontal, isMainReversed) = (false, true)
    }
    let isWrapReversed = style.flexWrap == .wrapReverse
    isCrossReversed = isMainHorizontal ? isWrapReversed : (isWrapReversed != isRightToLeft)
    isMultiLine = style.flexWrap != .noWrap
  }
}
