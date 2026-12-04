import DisplayList
import StyleOutput

/// One piece of an inline formatting context's content, in order, flattened
/// out of the box tree: what line breaking works through.
enum InlineItem: Sendable {
  /// A run of text with no soft wrap opportunity inside it.
  case text(TextSegment)

  /// A preserved tab, whose width depends on where it lands on the line.
  case tab(PreservedTab)

  /// The start of an inline box: an index into ``InlineContent/boxes``.
  case start(Int)

  /// The end of an inline box.
  case end(Int)

  /// An atomic inline: an index into ``InlineContent/atomics``.
  case atomic(Int)

  /// A preserved line feed: a forced line break.
  case forcedBreak

  /// A float: an index into ``InlineContent/floats``. It takes no room on
  /// the line; the line breaker hands it to the float context where it is
  /// met, and it never ends up in a line's items.
  case float(Int)

  /// An absolutely positioned box. It takes no room on the line; where it
  /// would have been is its static position (CSS 2, section 10.3.7).
  case absolute(StyledNodeID)
}

/// A run of text between two soft wrap opportunities, or from one to the
/// end of a text node.
struct TextSegment: Sendable {
  /// The text node.
  var node: StyledNodeID

  var style: ComputedStyle

  /// The text after white space collapsing (phase I).
  var text: String

  /// The advance width of `text`.
  var width: Double

  /// The width of the spaces at the end of `text` that are removed or hang
  /// when the line ends after this segment.
  var trailingSpaceWidth: Double

  /// Whether those spaces hang (preserved spaces that wrap) rather than are
  /// removed (collapsible spaces).
  var trailingSpacesHang: Bool

  /// Whether there is a soft wrap opportunity after the segment.
  var breaksAfter: Bool

  /// Whether the segment's spaces are collapsible, and so removed at the
  /// start and end of a line.
  var spacesCollapse: Bool { WhiteSpace.collapsesSpaces(style.whiteSpaceCollapse) }
}

/// A preserved tab in a text node.
struct PreservedTab: Sendable {
  var node: StyledNodeID
  var style: ComputedStyle

  /// Whether there is a soft wrap opportunity after the tab.
  var breaksAfter: Bool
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

  /// Whether the box has its left edge, and its right edge, at all (see
  /// ``Box/hasStartEdge``).
  var hasStartEdge: Bool
  var hasEndEdge: Bool

  /// How far relative positioning moves every piece of the box.
  var relativeOffset = Point.zero

  /// Margin, border, and padding on the left, where the box starts.
  var startWidth: Double {
    hasStartEdge ? marginLeft + edges.border.left + edges.padding.left : 0
  }

  /// Margin, border, and padding on the right, where the box ends.
  var endWidth: Double {
    hasEndEdge ? edges.padding.right + edges.border.right + marginRight : 0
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

/// An inline formatting context's content, flattened.
struct InlineContent: Sendable {
  var items: [InlineItem] = []
  var boxes: [InlineBoxInfo] = []
  var atomics: [AtomicInline] = []
  var floats: [LaidOutFloat] = []
}
