import DisplayList
import StyleOutput

/// Finds what `text-overflow` hides of a line that is laid out.
///
/// [CSS Overflow 4, section 4.1](https://drafts.csswg.org/css-overflow-4/#text-overflow):
/// "implementations must hide characters and atomic inline-level elements"
/// at the edge as needed to fit the mark, and "place the ellipsis/string
/// immediately adjacent to the applicable edge(s) of the remaining inline
/// content."
struct LineTruncator {
  let overflow: LineOverflow

  /// The style of the block container the lines are in, whose font and
  /// `direction` are those of the element with the `text-overflow`.
  let style: ComputedStyle
  let measurer: StyledTextMeasurer

  /// How far content may pass an edge without overflowing it, for what is
  /// lost in adding up widths.
  private static let tolerance = 0.01

  /// What replaces the content hidden at one edge.
  private struct Mark {
    var text: String
    var width: Double
  }

  /// What `line`, whose content goes from `contentLeft` to `contentRight`,
  /// hides, or nil when its content fits or is only clipped.
  func truncation(
    of line: LineFragment, contentLeft: Double, contentRight: Double
  ) -> LineTruncation? {
    let width = line.rectangle.size.width
    let marks = overflow.value.marks(in: style.direction)
    var left = contentLeft < -Self.tolerance ? mark(marks.left) : nil
    var right = contentRight > width + Self.tolerance ? mark(marks.right) : nil
    // "If there is insufficient space for both start and end
    // ellipses/strings, then only the end ellipsis/string should be rendered."
    if let leftWidth = left?.width, let rightWidth = right?.width, leftWidth + rightWidth > width {
      if style.direction == .leftToRight { left = nil } else { right = nil }
    }
    let spans = line.children.flatMap { LineSpan.spans(of: $0, offset: 0) }
    guard !spans.isEmpty, left != nil || right != nil else { return nil }
    var truncation = LineTruncation()
    if let right {
      let edge = LineSpan.visibleEnd(of: spans, limit: width - right.width + Self.tolerance)
      truncation.right = edge
      truncation.marks += fragment(for: right, at: edge, on: line)
    }
    if let left {
      let limit = Self.tolerance - left.width
      let edge = -LineSpan.visibleEnd(of: spans.map(\.mirrored), limit: limit)
      truncation.left = edge
      truncation.marks += fragment(for: left, at: edge - left.width, on: line)
    }
    return truncation
  }

  /// The text of an edge's mark and its width, or nil for `clip`.
  private func mark(_ mark: TextOverflow.Mark) -> Mark? {
    let text: String
    switch mark {
    case .clip: return nil
    case .ellipsis: text = "\u{2026}"
    case .string(let string): text = string
    }
    return Mark(text: text, width: measurer.width(of: text, in: style))
  }

  /// The mark's text, on the line's baseline: "The ellipsis is styled and
  /// baseline-aligned according to the block." Nothing for an empty string.
  private func fragment(for mark: Mark, at left: Double, on line: LineFragment) -> [TextFragment] {
    guard !mark.text.isEmpty else { return [] }
    let extents = measurer.extents(of: style)
    return [
      TextFragment(
        node: overflow.node,
        rectangle: Rectangle(
          left: left, top: line.baseline - extents.ascent, width: mark.width,
          height: extents.ascent + extents.descent),
        baseline: extents.ascent,
        text: mark.text,
        bidiLevel: style.direction == .rightToLeft ? 1 : 0
      )
    ]
  }
}
