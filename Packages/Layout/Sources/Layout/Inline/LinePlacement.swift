import StyleOutput
import Typesetting

/// One line's content placed from left to right, ready for vertical
/// alignment.
struct PlacedLine {
  var items: [PlacedItem]

  /// The width of the content, preserved hanging spaces included.
  var width: Double

  /// The width of preserved spaces hanging at the end.
  var hangingWidth: Double

  /// Whether the line exists at all (CSS 2, section 9.4.2).
  var exists: Bool
}

/// Turns a line Typesetting broke into placed items: text inside the
/// pieces of the inline boxes it is in, pieces inside the pieces of their
/// parents.
///
/// [CSS 2, section 9.4.2](https://drafts.csswg.org/css2/#inline-formatting):
/// "In an inline formatting context, boxes are laid out horizontally, one
/// after the other, beginning at the top of a containing block. Horizontal
/// margins, borders, and padding are respected between these boxes."
/// Typesetting has placed everything already, bidirectional reordering
/// included; this only nests it.
struct LinePlacement {
  let content: InlineContent
  let leaves: LineLeaves

  init(content: InlineContent, measurer: StyledTextMeasurer) {
    self.content = content
    leaves = LineLeaves(
      content: content, measurer: measurer, text: Array(content.paragraph.text.utf16))
  }

  /// `line` placed, with the static positions of `absolutes` on it.
  func place(_ line: TextLine, absolutes: [OutOfFlowMarker]) -> PlacedLine {
    var (found, hangingWidth) = leaves.leaves(of: line)
    for marker in absolutes {
      guard case .absolute(let node) = marker.kind else { continue }
      let left = LinePosition(line: line).left(of: marker.offset)
      found.append(
        LineLeaf(item: .absolute(node: node, left: left), box: marker.box, offset: marker.offset))
    }
    let pieces = line.inlineBoxFragments.map(piece)
    let tree = LineTree(content: content, leaves: found, pieces: pieces)
    return PlacedLine(
      items: tree.children(of: nil),
      width: line.width + hangingWidth,
      hangingWidth: hangingWidth,
      exists: exists(line, leaves: found)
    )
  }

  /// One fragment of an inline box as a piece with its border box.
  /// Typesetting's fragment is its margin box on the sides with an edge.
  private func piece(_ fragment: InlineBoxFragment) -> PlacedInline {
    let info = content.boxes[fragment.boxIndex]
    let hasLeftEdge = fragment.includesLeftEdge && info.hasLeftEdge
    let hasRightEdge = fragment.includesRightEdge && info.hasRightEdge
    let marginLeft = hasLeftEdge ? info.marginLeft : 0
    let marginRight = hasRightEdge ? info.marginRight : 0
    return PlacedInline(
      boxIndex: fragment.boxIndex,
      left: fragment.offset + marginLeft,
      width: fragment.width - marginLeft - marginRight,
      hasLeftEdge: hasLeftEdge,
      hasRightEdge: hasRightEdge
    )
  }

  /// Whether a line exists.
  ///
  /// Section 9.4.2: "Line boxes that contain no text, no preserved white
  /// space, no inline elements with non-zero margins, padding, or borders,
  /// and no other in-flow content (such as images, inline blocks or inline
  /// tables), and do not end with a preserved newline must be treated as
  /// zero-height line boxes for the purposes of determining the positions of
  /// any elements inside of them, and must be treated as not existing for
  /// any other purpose." Such a line makes no fragment: the empty inline
  /// boxes on it have nothing to paint.
  private func exists(_ line: TextLine, leaves: [LineLeaf]) -> Bool {
    if line.endsWithForcedBreak { return true }
    let hasContent = leaves.contains { leaf in
      switch leaf.item {
      case .atomic: true
      case .text(let text): !text.text.isEmpty
      case .absolute, .inline: false
      }
    }
    return hasContent
      || line.inlineBoxFragments.contains { content.boxes[$0.boxIndex].hasNonZeroEdges }
  }
}

/// Where a place in the paragraph's text is on a line, from the line's
/// left edge.
struct LinePosition {
  let line: TextLine

  /// The left edge of the character at `offset`, or the right edge of the
  /// one before it when nothing on the line starts there.
  func left(of offset: Int) -> Double {
    if let run = line.runs.first(where: { $0.run.range.lowerBound == offset }) {
      return run.offset
    }
    if let run = line.runs.first(where: { $0.run.range.contains(offset) }) {
      let before = run.run.glyphs.filter { $0.cluster < offset }.reduce(0) { $0 + $1.advance }
      return run.offset + before
    }
    if let run = line.runs.last(where: { $0.run.range.upperBound == offset }) {
      return run.offset + run.run.advance
    }
    return offset <= line.range.lowerBound ? 0 : line.width
  }
}
