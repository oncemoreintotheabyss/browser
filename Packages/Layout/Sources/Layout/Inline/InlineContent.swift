import DisplayList
import StyleOutput
import Typesetting

/// An inline formatting context's content: the paragraph Typesetting breaks
/// into lines, and what Layout needs to know about each part of it.
struct InlineContent: Sendable {
  /// The spans and inline boxes, for Typesetting. `paragraph.spans[i]`
  /// came from `sources[i]`, and `paragraph.inlineBoxes[i]` from
  /// `boxes[i]`.
  var paragraph = Paragraph(spans: [])

  var sources: [SpanSource] = []
  var boxes: [InlineBoxInfo] = []
  var atomics: [AtomicInline] = []
  var floats: [LaidOutFloat] = []

  /// Floats and absolutely positioned boxes, where they are in the text.
  var markers: [OutOfFlowMarker] = []

  /// The length of the paragraph's text in UTF-16 code units.
  var length = 0

  /// Where each span starts in the paragraph's text, in UTF-16 code units.
  var spanStarts: [Int] = []

  /// For each span of text, ``SourcedText/boundaries``: for each UTF-16
  /// offset into the span's text, its end included, the offset into its
  /// text node's text. Empty for other spans.
  var sourceOffsets: [[Int]] = []

  /// For each UTF-16 offset in `range` of the paragraph's text, its end
  /// included, the offset into the text node's text. `range` is inside
  /// one span of text, or reaches its end.
  func sourceOffsets(of range: Range<Int>) -> [Int] {
    guard let span = span(at: range.lowerBound), !sourceOffsets[span].isEmpty else {
      return Array(repeating: 0, count: range.count + 1)
    }
    let start = spanStarts[span]
    let offsets = sourceOffsets[span]
    return (range.lowerBound...range.upperBound).map { offsets[min($0 - start, offsets.count - 1)] }
  }

  /// The index of the span that holds the code unit at `offset`, or of the
  /// last span when there is none (`offset` is the end).
  func span(at offset: Int) -> Int? {
    let holding = spanStarts.indices.last { index in
      spanStarts[index] <= offset && offset < end(ofSpan: index)
    }
    return holding ?? (spanStarts.isEmpty ? nil : spanStarts.count - 1)
  }

  /// Where span `index` ends in the paragraph's text.
  func end(ofSpan index: Int) -> Int {
    index + 1 < spanStarts.count ? spanStarts[index + 1] : length
  }

  /// The innermost inline box that holds span `index`, or nil when it is
  /// directly in the block container.
  func box(holdingSpan index: Int) -> Int? {
    paragraph.inlineBoxes.lastIndex { $0.spans.contains(index) }
  }

  /// The box that `box` is directly inside, or nil.
  func parent(of box: Int) -> Int? {
    let spans = paragraph.inlineBoxes[box].spans
    return paragraph.inlineBoxes[..<box].lastIndex {
      $0.spans.lowerBound <= spans.lowerBound && spans.upperBound <= $0.spans.upperBound
    }
  }
}

/// Where a span of the paragraph came from.
enum SpanSource: Sendable {
  /// A text node's text, after white space processing (phase I).
  case text(node: StyledNodeID, style: ComputedStyle)

  /// An atomic inline: an index into ``InlineContent/atomics``.
  case atomic(Int)

  /// The empty text an empty inline box holds, which gives it a place.
  case empty
}

/// A float or an absolutely positioned box among inline content. It takes
/// no room in the paragraph; it is where it is in the text.
struct OutOfFlowMarker: Sendable {
  enum Kind: Sendable {
    /// An index into ``InlineContent/floats``.
    case float(Int)

    /// An absolutely positioned box, whose static position is here.
    case absolute(StyledNodeID)
  }

  var kind: Kind

  /// The UTF-16 offset into the paragraph's text it comes before.
  var offset: Int

  /// The innermost inline box it is in, or nil.
  var box: Int?
}

/// What an inline box contributes to the lines it is on.
struct InlineBoxInfo: Sendable {
  var node: StyledNodeID?
  var style: ComputedStyle
  var edges: BoxEdges

  /// The used left and right margins: `auto` is 0
  /// ([CSS 2, section 10.3.1](https://drafts.csswg.org/css2/#inline-width)).
  var marginLeft: Double
  var marginRight: Double

  /// Whether the box has its start edge, and its end edge, at all (see
  /// ``Box/hasStartEdge``).
  var hasStartEdge: Bool
  var hasEndEdge: Bool

  /// How far relative positioning moves every piece of the box.
  var relativeOffset = Point.zero

  private var isLeftToRight: Bool { style.direction != .rightToLeft }

  /// Whether the box's left side is one it has: its start side when it is
  /// left to right, its end side otherwise.
  var hasLeftEdge: Bool { isLeftToRight ? hasStartEdge : hasEndEdge }
  var hasRightEdge: Bool { isLeftToRight ? hasEndEdge : hasStartEdge }

  /// Margin, border, and padding on the left and on the right.
  var leftWidth: Double { marginLeft + edges.border.left + edges.padding.left }
  var rightWidth: Double { edges.padding.right + edges.border.right + marginRight }

  /// The box for Typesetting: its edges on its start and end sides, those
  /// it has, and its line breaking properties.
  func typesetting(spans: Range<Int>) -> InlineBox {
    let startWidth = isLeftToRight ? leftWidth : rightWidth
    let endWidth = isLeftToRight ? rightWidth : leftWidth
    return InlineBox(
      spans: spans,
      startEdge: hasStartEdge ? startWidth : 0,
      endEdge: hasEndEdge ? endWidth : 0,
      direction: isLeftToRight ? .leftToRight : .rightToLeft,
      whiteSpace: WhiteSpace.typesetting(style),
      wordBreak: WhiteSpace.wordBreak(style),
      overflowWrap: WhiteSpace.overflowWrap(style),
      lineBreak: TextSpacing.lineBreak(style)
    )
  }

  /// Whether the box has margins, padding, or borders that keep a line it is
  /// on from being treated as empty (CSS 2, section 9.4.2).
  var hasNonZeroEdges: Bool {
    marginLeft != 0 || marginRight != 0 || edges.horizontal != 0 || edges.vertical != 0
  }
}

/// An atomic inline, laid out already, waiting to be placed on a line.
struct AtomicInline: Sendable {
  var block: LaidOutBlock

  /// The style of the box, for its `vertical-align`.
  var style: ComputedStyle

  /// The width of its margin box: what it takes up on the line.
  var outerWidth: Double {
    block.fragment.margin.left + block.fragment.borderBox.size.width
      + block.fragment.margin.right
  }
}
