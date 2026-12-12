import StyleOutput

extension ComputedStyle {
  /// Whether the box scrolls horizontally (`horizontally`) or vertically:
  /// its `overflow` on that axis is scrollable.
  ///
  /// [CSS Overflow 3, section 3.1](https://drafts.csswg.org/css-overflow-3/#overflow-control):
  /// "The visible and clip values are known as the non-scrollable values.
  /// [...] However, if the other axis specifies a scrollable value, a
  /// specified value of visible computes to auto, enabling scrolling in its
  /// axis." Style passes the keywords through as specified, so that rule
  /// is applied here; `clip` never scrolls.
  func scrolls(horizontally: Bool) -> Bool {
    let own = horizontally ? overflowX : overflowY
    let other = horizontally ? overflowY : overflowX
    if own == .visible { return Self.isScrollable(other) }
    return Self.isScrollable(own)
  }

  private static func isScrollable(_ value: Overflow) -> Bool {
    value != .visible && value != .clip
  }
}
