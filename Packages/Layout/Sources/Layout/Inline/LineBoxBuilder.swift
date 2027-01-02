import DisplayList
import StyleOutput

/// Turns one line's placed items into a line fragment: aligns them
/// vertically, sizes the line box, and applies `text-align`.
struct LineBoxBuilder {
  let content: InlineContent
  let measurer: StyledTextMeasurer

  /// The block container's style: the strut's font and line height, and
  /// `direction`.
  let container: ComputedStyle

  /// How the line is aligned: `text-align`, or `text-align-last`.
  let alignment: TextAlign

  /// The width of the line box.
  let available: Double

  /// How far the content starts from the line box's start edge:
  /// `text-indent`.
  var indent = 0.0

  /// How much room justification added at each opportunity, or nil when it did not.
  var spaceJustification: Double?

  /// The `text-overflow` of the line, or nil when nothing of it is hidden.
  var overflow: LineOverflow?

  /// The ellipsis after the content, or nil on a line nothing was cut after.
  ///
  /// [CSS Overflow 4, section 4.2](https://drafts.csswg.org/css-overflow-4/#block-ellipsis):
  /// "The block overflow ellipsis is wrapped in an anonymous inline whose
  /// parent is the block container's root inline box. This inline is assigned
  /// line-height: 0." So it never makes the line taller.
  var ellipsis: LineMark?

  /// The line fragment for `items`, which take `width`, of which
  /// `hangingWidth` hangs at the end. `origin` is the top-left corner of the
  /// line box in the block container's border box.
  func line(
    _ items: [PlacedItem],
    width: Double,
    hangingWidth: Double,
    origin: Point
  ) -> LineFragment {
    // "On a block container element whose content is composed of
    // inline-level elements, 'line-height' specifies the minimal height of
    // line boxes within the element. [...] exactly as if each line box
    // starts with a zero-width inline box with the element's font and line
    // height properties. We call that imaginary box a "strut.""
    // (CSS 2, section 10.8.1)
    let strut = InlineMetrics(style: container, measurer: measurer)
    let aligned = VerticalAlignment(content: content, measurer: measurer)
      .align(items, in: strut)
    var extent = (top: -strut.ascentWithLeading, bottom: strut.descentWithLeading)
    for item in aligned where item.lineRelative == nil {
      extent.top = min(extent.top, item.shift + item.subtreeTop)
      extent.bottom = max(extent.bottom, item.shift + item.subtreeBottom)
    }
    // Boxes aligned to the top or bottom of the line box go last, and only
    // make it taller when they are taller than it: top-aligned ones extend
    // it downward, then bottom-aligned ones upward.
    let lineRelative = Self.lineRelativeSubtrees(in: aligned)
    for (kind, height) in lineRelative where kind == .top {
      extent.bottom = max(extent.bottom, extent.top + height)
    }
    for (kind, height) in lineRelative where kind == .bottom {
      extent.top = min(extent.top, extent.bottom - height)
    }
    let contentWidth = width - hangingWidth
    let ellipsisWidth = ellipsis?.width ?? 0
    // The ellipsis is at the line's end, and aligned with the rest of it.
    let start = alignmentOffset(contentWidth: contentWidth + ellipsisWidth)
    let left = container.direction == .rightToLeft ? start + ellipsisWidth : start
    let placement = FragmentPlacement(
      content: content,
      measurer: measurer,
      lineTop: extent.top,
      lineBottom: extent.bottom,
      offset: left,
      spaceJustification: spaceJustification
    )
    var line = LineFragment(
      rectangle: Rectangle(
        left: origin.x,
        top: origin.y,
        width: available,
        height: extent.bottom - extent.top
      ),
      baseline: -extent.top,
      children: aligned.map { placement.fragment(for: $0, parentBaseline: 0, parentOrigin: .zero) }
    )
    if let ellipsis {
      let edge = container.direction == .rightToLeft ? start : left + contentWidth
      line.ellipsis = measurer.fragment(for: ellipsis, at: edge, on: line, style: container)
    }
    return truncated(line, left: start, right: start + contentWidth + ellipsisWidth)
  }

  /// `line` with what `text-overflow` hides of it, whose content goes from
  /// `left` to `right`.
  private func truncated(_ line: LineFragment, left: Double, right: Double) -> LineFragment {
    guard let overflow else { return line }
    var line = line
    line.truncation = LineTruncator(overflow: overflow, style: container, measurer: measurer)
      .truncation(of: line, contentLeft: left, contentRight: right)
    return line
  }

  /// The heights of the aligned subtrees of every item aligned to the top or
  /// bottom of the line box, at any depth.
  private static func lineRelativeSubtrees(
    in items: [AlignedItem]
  ) -> [(AlignedItem.LineRelative, Double)] {
    items.flatMap { item in
      var found = lineRelativeSubtrees(in: item.children)
      if let kind = item.lineRelative {
        found.insert((kind, item.subtreeBottom - item.subtreeTop), at: 0)
      }
      return found
    }
  }

  /// How far the content of the line moves right.
  ///
  /// [CSS Text 3, section 7.1](https://drafts.csswg.org/css-text-3/#text-align-property):
  /// `start` and `end` are the line's start and end edges for the block
  /// container's `direction`. "If (after justification, if any) the inline
  /// contents of a line box are too long to fit within it, then the
  /// contents are start-aligned". A justified line has no free space left,
  /// and the others under `justify` are at the start.
  private func alignmentOffset(contentWidth: Double) -> Double {
    let free = available - indent - contentWidth
    let isRightToLeft = container.direction == .rightToLeft
    return (isRightToLeft ? 0 : indent) + shareOnLeft(of: free, isRightToLeft: isRightToLeft)
  }

  /// How much of the free space beside the content goes on its left.
  private func shareOnLeft(of free: Double, isRightToLeft: Bool) -> Double {
    if free < 0 {
      return isRightToLeft ? free : 0
    }
    switch alignment {
    case .blocksCenter, .center: return free / 2
    case .blocksLeft, .left: return 0
    case .blocksRight, .right: return free
    case .end: return isRightToLeft ? 0 : free
    case .justify, .start: return isRightToLeft ? free : 0
    }
  }
}
