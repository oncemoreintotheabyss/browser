import StyleOutput

/// A flex container's axes: which physical axis is main, and which way
/// items and lines run.
///
/// [CSS Flexible Box Layout 1, sections 2 and 5](https://drafts.csswg.org/css-flexbox-1/#box-model):
/// a row's main axis is the container's inline axis, a column's its block
/// axis, and `-reverse` swaps the main start and end; `wrap-reverse` swaps
/// the cross start and end.
/// [CSS Writing Modes 4, section 3.2](https://drafts.csswg.org/css-writing-modes-4/#block-flow)
/// gives the physical axes: in `horizontal-tb` the inline axis runs left
/// to right and blocks top to bottom; in the vertical and sideways modes
/// the inline axis runs top to bottom (bottom to top in `sideways-lr`)
/// and blocks right to left (`vertical-rl`, `sideways-rl`) or left to
/// right; `direction: rtl` reverses the inline axis.
struct FlexAxes: Hashable, Sendable {
  /// Whether the main axis is horizontal.
  var isMainHorizontal: Bool
  /// Whether items run from the right or the bottom: the main start is at
  /// the physical end of its axis.
  var isMainReversed: Bool
  /// Whether lines stack from the right or the bottom.
  var isCrossReversed: Bool
  /// Whether items may wrap onto more lines.
  var isMultiLine: Bool
  /// Whether the main axis is the inline axis (`row`, `row-reverse`).
  var isMainInline: Bool
  /// On an inline main axis, whether the main start is line-left (CSS
  /// Writing Modes 4, section 6.4): the left in horizontal writing, the
  /// top in vertical writing, the bottom in `sideways-lr`.
  var isLineLeftAtMainStart: Bool

  init(container style: ComputedStyle) {
    let isRow = style.flexDirection == .row || style.flexDirection == .rowReverse
    let isFlexReversed =
      style.flexDirection == .rowReverse || style.flexDirection == .columnReverse
    let isWrapReversed = style.flexWrap == .wrapReverse
    let isHorizontalWritingMode = style.writingMode == .horizontalTopToBottom
    let isInlineReversed =
      (style.direction == .rightToLeft) != (style.writingMode == .sidewaysLeftToRight)
    let isBlockReversed =
      style.writingMode == .verticalRightToLeft || style.writingMode == .sidewaysRightToLeft
    isMainHorizontal = isRow == isHorizontalWritingMode
    isMainReversed = (isRow ? isInlineReversed : isBlockReversed) != isFlexReversed
    isCrossReversed = (isRow ? isBlockReversed : isInlineReversed) != isWrapReversed
    isMultiLine = style.flexWrap != .noWrap
    isMainInline = isRow
    isLineLeftAtMainStart = isMainReversed == (style.writingMode == .sidewaysLeftToRight)
  }
}
