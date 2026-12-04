import StyleOutput

/// Something on a line with its horizontal position worked out, relative to
/// the start of the line, before text alignment.
indirect enum PlacedItem: Sendable {
  case text(PlacedText)
  case inline(PlacedInline)

  /// An atomic inline: its index, and where its left margin edge is.
  case atomic(index: Int, left: Double)

  /// The static position of an absolutely positioned box: where on the
  /// line it would have started.
  case absolute(node: StyledNodeID, left: Double)
}

struct PlacedText: Sendable {
  var node: StyledNodeID
  var style: ComputedStyle
  var text: String
  var left: Double
  var width: Double
}

/// One piece of an inline box: the part of it on one line.
struct PlacedInline: Sendable {
  var boxIndex: Int

  /// The left edge of the piece's border box.
  var left: Double

  /// The width of the piece's border box.
  var width = 0.0

  /// Whether this piece has the box's left edge, and its right edge
  /// ([CSS 2, section 9.4.2](https://drafts.csswg.org/css2/#inline-formatting):
  /// "When an inline box is split, margins, borders, and padding have no
  /// visual effect where the split occurs").
  var hasStartEdge: Bool
  var hasEndEdge = false

  var children: [PlacedItem] = []
}

/// Lays out one line's items from left to right.
///
/// [CSS 2, section 9.4.2](https://drafts.csswg.org/css2/#inline-formatting):
/// "In an inline formatting context, boxes are laid out horizontally, one
/// after the other, beginning at the top of a containing block. Horizontal
/// margins, borders, and padding are respected between these boxes."
/// Everything is laid out left to right: bidirectional reordering is not
/// done yet.
struct HorizontalPlacement {
  let widths: InlineWidths

  /// The inline boxes that are open, outermost first. A box still open at
  /// the end of a line continues on the next one.
  private(set) var openBoxes: [Int] = []

  /// How far from the start of the line the next item goes.
  private var cursor = 0.0
  private var root: [PlacedItem] = []
  private var frames: [PlacedInline] = []

  init(widths: InlineWidths) {
    self.widths = widths
  }

  /// Places one line's items, and answers them with the width they take.
  mutating func place(_ items: [InlineItem]) -> (items: [PlacedItem], width: Double) {
    cursor = 0
    root = []
    frames = openBoxes.map { PlacedInline(boxIndex: $0, left: 0, hasStartEdge: false) }
    for item in items {
      place(item)
    }
    openBoxes = frames.map(\.boxIndex)
    while !frames.isEmpty {
      close(hasEndEdge: false)
    }
    return (root, cursor)
  }

  private mutating func place(_ item: InlineItem) {
    switch item {
    case .text(let segment):
      appendText(segment.node, style: segment.style, text: segment.text, width: segment.width)
    case .tab(let tab):
      let width = widths.tabWidth(at: cursor, style: tab.style)
      let text = PlacedText(
        node: tab.node, style: tab.style, text: "\t", left: cursor, width: width)
      append(.text(text))
      cursor += width
    case .start(let index):
      let info = widths.content.boxes[index]
      if info.hasStartEdge { cursor += info.marginLeft }
      frames.append(PlacedInline(boxIndex: index, left: cursor, hasStartEdge: info.hasStartEdge))
      if info.hasStartEdge { cursor += info.edges.border.left + info.edges.padding.left }
    case .end:
      close(hasEndEdge: widths.content.boxes[frames[frames.count - 1].boxIndex].hasEndEdge)
    case .atomic(let index):
      append(.atomic(index: index, left: cursor))
      cursor += widths.content.atomics[index].outerWidth
    case .absolute(let node):
      append(.absolute(node: node, left: cursor))
    case .float, .forcedBreak:
      break
    }
  }

  /// Ends the innermost open piece of an inline box.
  private mutating func close(hasEndEdge: Bool) {
    var piece = frames.removeLast()
    let info = widths.content.boxes[piece.boxIndex]
    if hasEndEdge { cursor += info.edges.padding.right + info.edges.border.right }
    piece.width = cursor - piece.left
    piece.hasEndEdge = hasEndEdge
    append(.inline(piece))
    if hasEndEdge { cursor += info.marginRight }
  }

  /// Appends text, joining it to the text before it when that came from the
  /// same text node.
  private mutating func appendText(
    _ node: StyledNodeID,
    style: ComputedStyle,
    text: String,
    width: Double
  ) {
    var siblings = frames.last?.children ?? root
    if case .text(var previous) = siblings.last, previous.node == node, previous.text != "\t" {
      previous.text += text
      previous.width += width
      siblings[siblings.count - 1] = .text(previous)
      if frames.isEmpty { root = siblings } else { frames[frames.count - 1].children = siblings }
    } else {
      append(.text(PlacedText(node: node, style: style, text: text, left: cursor, width: width)))
    }
    cursor += width
  }

  private mutating func append(_ item: PlacedItem) {
    if frames.isEmpty {
      root.append(item)
    } else {
      frames[frames.count - 1].children.append(item)
    }
  }
}
