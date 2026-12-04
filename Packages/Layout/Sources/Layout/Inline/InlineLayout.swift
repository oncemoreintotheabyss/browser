import DisplayList
import StyleOutput

/// Lays out an inline formatting context: the inline-level children of one
/// block container, in line boxes stacked from the top of its content box.
///
/// [CSS 2, section 9.4.2](https://drafts.csswg.org/css2/#inline-formatting):
/// "When several inline-level boxes cannot fit horizontally within a single
/// line box, they are distributed among two or more vertically-stacked line
/// boxes. Thus, a paragraph is a vertical stack of line boxes. Line boxes
/// are stacked with no vertical separation (except as specified elsewhere)
/// and they never overlap."
struct InlineLayout {
  let measurer: StyledTextMeasurer

  /// The line boxes, and the distance from the top of the first to the
  /// bottom of the last.
  struct Result {
    var lines: [Fragment] = []
    var height = 0.0
  }

  /// Lays out `content` in line boxes `width` wide whose first top-left
  /// corner is `origin` in the container's border box.
  func layout(
    _ content: InlineContent,
    container: ComputedStyle,
    width: Double,
    origin: Point
  ) -> Result {
    let widths = InlineWidths(content: content, measurer: measurer)
    var breaker = LineBreaker(widths: widths, available: width)
    var placement = HorizontalPlacement(widths: widths)
    let trimming = LineTrimming(measurer: measurer)
    let builder = LineBoxBuilder(
      content: content,
      measurer: measurer,
      container: container,
      available: width
    )
    var result = Result()
    for line in breaker.lines(of: content.items) {
      let (items, trailingHangingWidth) = trimming.trimmed(line)
      var hangingWidth = trailingHangingWidth
      let placed = placement.place(items)
      guard Self.exists(items, endsWithForcedBreak: line.endsWithForcedBreak, in: content) else {
        continue
      }
      // Spaces before a forced break hang only if they would overflow
      // (CSS Text 3, section 4.1.2: "conditionally hang").
      if line.endsWithForcedBreak, placed.width <= width {
        hangingWidth = 0
      }
      let fragment = builder.line(
        placed.items,
        width: placed.width,
        hangingWidth: hangingWidth,
        origin: Point(x: origin.x, y: origin.y + result.height)
      )
      result.lines.append(.line(fragment))
      result.height += fragment.rectangle.size.height
    }
    return result
  }

  /// Whether a line exists at all.
  ///
  /// Section 9.4.2: "Line boxes that contain no text, no preserved white
  /// space, no inline elements with non-zero margins, padding, or borders,
  /// and no other in-flow content (such as images, inline blocks or inline
  /// tables), and do not end with a preserved newline must be treated as
  /// zero-height line boxes for the purposes of determining the positions of
  /// any elements inside of them, and must be treated as not existing for
  /// any other purpose." Such a line makes no fragment: the empty inline
  /// boxes on it have nothing to paint.
  static func exists(
    _ items: [InlineItem],
    endsWithForcedBreak: Bool,
    in content: InlineContent
  ) -> Bool {
    if endsWithForcedBreak { return true }
    return items.contains { item in
      switch item {
      case .atomic, .tab: true
      case .end(let index), .start(let index): content.boxes[index].hasNonZeroEdges
      case .forcedBreak: false
      case .text(let segment): !segment.text.isEmpty
      }
    }
  }
}
