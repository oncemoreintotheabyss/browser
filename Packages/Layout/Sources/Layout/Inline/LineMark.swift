import DisplayList
import StyleOutput

/// Text layout adds to a line that no text node has: what `text-overflow`
/// puts at an edge, or the ellipsis at the end of the last line that shows in
/// a line-clamp container.
struct LineMark: Hashable, Sendable {
  /// The block container the line is in, or the element around an anonymous
  /// one, whose style the mark has.
  var node: StyledNodeID
  var text: String
  var width: Double
}

extension StyledTextMeasurer {
  /// The horizontal ellipsis at the end of a line in a block container with
  /// `style`.
  func ellipsis(for node: StyledNodeID, style: ComputedStyle) -> LineMark {
    LineMark(node: node, text: "\u{2026}", width: width(of: "\u{2026}", in: style))
  }

  /// The fragment of `mark` on the baseline of `line`, `left` from its left
  /// edge: "The ellipsis is styled and baseline-aligned according to the
  /// block" ([CSS Overflow 4, section 4.1](https://drafts.csswg.org/css-overflow-4/#text-overflow)).
  func fragment(
    for mark: LineMark, at left: Double, on line: LineFragment, style: ComputedStyle
  ) -> TextFragment {
    let extents = extents(of: style)
    return TextFragment(
      node: mark.node,
      rectangle: Rectangle(
        left: left, top: line.baseline - extents.ascent, width: mark.width,
        height: extents.ascent + extents.descent),
      baseline: extents.ascent,
      text: mark.text,
      bidiLevel: style.direction == .rightToLeft ? 1 : 0
    )
  }
}
