import DisplayList
import StyleOutput

/// Turns aligned items into fragments, once the line box's extent is known.
///
/// Positions are worked out in the line box's coordinates (its top-left
/// corner is 0, 0) and written relative to the parent fragment.
struct FragmentPlacement {
  let content: InlineContent
  let measurer: StyledTextMeasurer

  /// The top and bottom of the line box, relative to its baseline.
  let lineTop: Double
  let lineBottom: Double

  /// How far `text-align` moves everything right.
  let offset: Double

  /// How much room justification added at each opportunity, or nil when it did not.
  var spaceJustification: Double?

  /// The fragment for `item`, whose parent's baseline is `parentBaseline`
  /// below the line's baseline and whose parent fragment's top-left corner
  /// is at `parentOrigin` in the line box.
  func fragment(for item: AlignedItem, parentBaseline: Double, parentOrigin: Point) -> Fragment {
    let baseline: Double
    switch item.lineRelative {
    case .top: baseline = lineTop - item.subtreeTop
    case .bottom: baseline = lineBottom - item.subtreeBottom
    case nil: baseline = parentBaseline + item.shift
    }
    // The baseline's distance from the top of the line box.
    let baselineY = baseline - lineTop
    switch item.item {
    case .text(let text):
      let extents = measurer.extents(of: text.style)
      return .text(
        TextFragment(
          node: text.node,
          rectangle: Rectangle(
            left: text.left + offset - parentOrigin.x,
            top: baselineY - extents.ascent - parentOrigin.y,
            width: text.width,
            height: extents.ascent + extents.descent
          ),
          baseline: extents.ascent,
          text: text.text,
          bidiLevel: text.level,
          sourceOffsets: content.sourceOffsets(of: text.range),
          caretPositions: text.caretPositions,
          spaceJustification: spaceJustification
        )
      )
    case .inline(let piece):
      return .box(inlineFragment(piece, item: item, baseline: baseline, parentOrigin: parentOrigin))
    case .absolute(let node, let left):
      // The static position of a box that was inline-level: where it
      // would have started on the line, at the top of the line box.
      return StaticPosition.placeholder(
        for: node,
        at: Rectangle(
          left: left + offset - parentOrigin.x,
          top: -parentOrigin.y,
          width: 0,
          height: 0
        )
      )
    case .atomic(let index, let left):
      let atomic = content.atomics[index]
      var fragment = atomic.block.fragment
      let marginTop = baselineY - AtomicBaseline(block: atomic.block, style: atomic.style).ascent
      fragment.borderBox.origin = Point(
        x: left + offset + fragment.margin.left - parentOrigin.x + atomic.block.relativeOffset.x,
        y: marginTop + fragment.margin.top - parentOrigin.y + atomic.block.relativeOffset.y
      )
      return .box(fragment)
    }
  }

  /// The fragment of one piece of an inline box.
  ///
  /// [CSS 2, section 10.6.1](https://drafts.csswg.org/css2/#inline-non-replaced):
  /// "The height of the content area should be based on the font, but this
  /// specification does not specify how." It is the font's ascent plus
  /// descent. "The vertical padding, border and margin of an inline,
  /// non-replaced box start at the top and bottom of the content area, and
  /// has nothing to do with the line-height."
  private func inlineFragment(
    _ piece: PlacedInline,
    item: AlignedItem,
    baseline: Double,
    parentOrigin: Point
  ) -> BoxFragment {
    let info = content.boxes[piece.boxIndex]
    let extents = measurer.extents(of: info.style)
    let edges = info.edges
    let border = EdgeSizes(
      top: edges.border.top,
      right: piece.hasRightEdge ? edges.border.right : 0,
      bottom: edges.border.bottom,
      left: piece.hasLeftEdge ? edges.border.left : 0
    )
    let padding = EdgeSizes(
      top: edges.padding.top,
      right: piece.hasRightEdge ? edges.padding.right : 0,
      bottom: edges.padding.bottom,
      left: piece.hasLeftEdge ? edges.padding.left : 0
    )
    let origin = Point(
      x: piece.left + offset,
      y: baseline - lineTop - extents.ascent - padding.top - border.top
    )
    return BoxFragment(
      kind: .inline,
      node: info.node,
      // Relative positioning moves every piece, and the children with it.
      borderBox: Rectangle(
        left: origin.x - parentOrigin.x + info.relativeOffset.x,
        top: origin.y - parentOrigin.y + info.relativeOffset.y,
        width: piece.width,
        height: extents.ascent + extents.descent + padding.vertical + border.vertical
      ),
      margin: EdgeSizes(
        top: 0,
        right: piece.hasRightEdge ? info.marginRight : 0,
        bottom: 0,
        left: piece.hasLeftEdge ? info.marginLeft : 0
      ),
      border: border,
      padding: padding,
      children: item.children.map {
        fragment(for: $0, parentBaseline: baseline, parentOrigin: origin)
      }
    )
  }
}
