import StyleOutput

extension ComputedStyle {
  /// Whether the box scrolls horizontally (`horizontally`) or vertically:
  /// its `overflow` on that axis is scrollable.
  ///
  /// [CSS Overflow 3, section 3.1](https://drafts.csswg.org/css-overflow-3/#overflow-control):
  /// "The visible and clip values are known as the non-scrollable values."
  /// Style has already turned `visible` beside a scrollable value into
  /// `auto`, so the computed value of the axis decides alone.
  func scrolls(horizontally: Bool) -> Bool {
    let value = horizontally ? overflowX : overflowY
    return value != .visible && value != .clip
  }
}
