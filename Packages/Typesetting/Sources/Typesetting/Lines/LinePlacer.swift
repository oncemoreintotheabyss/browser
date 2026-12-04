/// Places a line's pieces, already in visual order, from left to right:
/// runs, atomic inlines, and the inline box edges between them.
///
/// CSS Writing Modes 3 §2.4.5: "For each line box, UAs must take the
/// fragments of each inline box and assign the margins, borders, and
/// padding in visual order (not logical order). The start-most fragment
/// on the first line box in which the box appears has the start edge's
/// margin, border, and padding; and the end-most fragment on the last line
/// box in which the box appears has the end edge's margin, border, and
/// padding." A fragment is a stretch of visually adjacent pieces that are
/// all in the box. Where several boxes' fragments end and start between
/// two pieces, the inner ones' right edges come first and the outer ones'
/// left edges first.
struct LinePlacer {
  let session: ShapingSession
  let tree: InlineBoxTree

  /// The boxes whose start edge, and whose end edge, is on this line.
  let startingBoxes: Set<Int>
  let endingBoxes: Set<Int>

  private(set) var runs: [LineRun] = []
  private(set) var atomicInlines: [LineAtomicInline] = []
  private(set) var fragments: [InlineBoxFragment] = []

  /// How far right the next thing goes; at the end, the line's width.
  private(set) var position = 0.0

  /// Each open fragment's left side, by box.
  private var openFragments: [Int: InlineBoxFragment] = [:]
  private var seenBoxes: Set<Int> = []

  /// The last letter spacing unit placed, which the next one is spaced
  /// from.
  private var previousUnit: LetterSpacing.Unit?
  private var lastPieceIndex: [Int: Int] = [:]

  init(session: ShapingSession, tree: InlineBoxTree, line: Range<Int>, boxes: Set<Int>) {
    self.session = session
    self.tree = tree
    startingBoxes = boxes.filter { tree.startsOnLine($0, line: line) }
    endingBoxes = boxes.filter { tree.endsOnLine($0, line: line) }
  }

  mutating func place(_ pieces: [LinePiece]) {
    for (index, piece) in pieces.enumerated() {
      for box in piece.boxes {
        lastPieceIndex[box] = index
      }
    }
    var previous: Set<Int> = []
    for (index, piece) in pieces.enumerated() {
      close(previous.subtracting(piece.boxes), afterPiece: index - 1)
      open(piece.boxes.subtracting(previous))
      if let item = piece.item {
        place(item)
      }
      previous = piece.boxes
    }
    close(previous, afterPiece: pieces.count - 1)
    fragments.sort { ($0.boxIndex, $0.offset) < ($1.boxIndex, $1.offset) }
  }

  private mutating func place(_ item: TextItem) {
    let text = session.text
    let spacing = text.spans[item.spanIndex].letterSpacing
    if text.isTab(item.range.lowerBound) {
      // A tab draws nothing, and what follows it starts at the stop.
      position = session.tabStops(ofSpan: item.spanIndex).end(ofTabAt: position)
      previousUnit = nil
      return
    }
    if let atomicInline = text.atomicInlines[item.spanIndex] {
      let unit = LetterSpacing.Unit(
        offset: text.offsets[item.range.lowerBound], spacing: spacing, isAtomicInline: true)
      position += previousUnit.map { LetterSpacing.gap(between: $0, and: unit) } ?? 0
      previousUnit = unit
      atomicInlines.append(
        LineAtomicInline(
          atomicInline: atomicInline,
          spanIndex: item.spanIndex,
          offset: position,
          bidiLevel: item.level
        ))
      position += atomicInline.width
      return
    }
    for shaped in session.runs(of: item) {
      let (run, leadingGap) = LetterSpacing.spaced(
        shaped, spacing: spacing, after: &previousUnit, text: text)
      position += leadingGap
      runs.append(
        LineRun(run: run, offset: position, spanIndex: item.spanIndex, bidiLevel: item.level))
      position += run.advance
    }
  }

  /// Opens fragments, outermost first. A box's first fragment on the line
  /// is its left-most and may take its left edge.
  private mutating func open(_ boxes: Set<Int>) {
    for box in boxes.sorted(by: { tree.depth(of: $0) < tree.depth(of: $1) }) {
      let edge = seenBoxes.contains(box) ? nil : leftEdge(of: box)
      seenBoxes.insert(box)
      openFragments[box] = InlineBoxFragment(
        boxIndex: box,
        offset: position,
        width: 0,
        includesLeftEdge: edge != nil,
        includesRightEdge: false
      )
      position += edge ?? 0
    }
  }

  /// Closes fragments, innermost first. A box's fragment that ends after
  /// its last piece on the line is its right-most and may take its right
  /// edge.
  private mutating func close(_ boxes: Set<Int>, afterPiece index: Int) {
    for box in boxes.sorted(by: { tree.depth(of: $0) > tree.depth(of: $1) }) {
      guard var fragment = openFragments.removeValue(forKey: box) else { continue }

      let edge = lastPieceIndex[box] == index ? rightEdge(of: box) : nil
      position += edge ?? 0
      fragment.includesRightEdge = edge != nil
      fragment.width = position - fragment.offset
      fragments.append(fragment)
    }
  }

  /// The width of a box's left edge if the line has it: the start edge of
  /// a left-to-right box, the end edge of a right-to-left one.
  private func leftEdge(of box: Int) -> Double? {
    let inlineBox = tree.boxes[box]
    return inlineBox.direction == .leftToRight
      ? (startingBoxes.contains(box) ? inlineBox.startEdge : nil)
      : (endingBoxes.contains(box) ? inlineBox.endEdge : nil)
  }

  /// The width of a box's right edge if the line has it.
  private func rightEdge(of box: Int) -> Double? {
    let inlineBox = tree.boxes[box]
    return inlineBox.direction == .leftToRight
      ? (endingBoxes.contains(box) ? inlineBox.endEdge : nil)
      : (startingBoxes.contains(box) ? inlineBox.startEdge : nil)
  }
}
