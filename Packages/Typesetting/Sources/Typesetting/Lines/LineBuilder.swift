/// Turns a fitted line into what is drawn: its glyph runs, atomic inlines,
/// and inline box fragments, in drawing order, each at its place.
struct LineBuilder {
  let session: ShapingSession
  let itemizer: TextItemizer
  let bidi: BidiText
  let advances: AdvanceTable
  let tree: InlineBoxTree

  /// The paragraph's embedding level, for a line with no text at all.
  let baseLevel: UInt8

  func line(for fitted: FittedLine) -> TextLine {
    // Rule L1 looks at the whole line, hanging white space included; only
    // the content is shaped.
    let lineLevels = bidi.levels(ofLine: fitted.range)
    let levels = Array(lineLevels.prefix(fitted.content.count))
    let items = itemizer.items(in: fitted.content, levels: levels)
    let pieces = self.pieces(of: items, on: fitted, lineLevels: lineLevels)
    let order = BidiLineOrder.visualOrder(levels: pieces.map(\.level))

    var placer = LinePlacer(
      session: session, tree: tree, line: fitted.range,
      boxes: pieces.reduce(into: Set<Int>()) { $0.formUnion($1.boxes) })
    placer.place(order.map { pieces[$0] })

    let text = session.text
    let metrics = spanIndices(of: fitted).compactMap { session.metrics(ofSpan: $0) }
    return TextLine(
      range: text.codeUnitRange(of: fitted.range),
      runs: placer.runs,
      width: placer.position,
      trailingWhitespaceWidth: advances.advanceWidth(of: fitted.contentEnd..<fitted.hangingEnd),
      ascent: metrics.map(\.ascent).max() ?? 0,
      descent: metrics.map(\.descent).max() ?? 0,
      lineGap: metrics.map(\.lineGap).max() ?? 0,
      endsWithForcedBreak: fitted.isForced,
      atomicInlines: placer.atomicInlines,
      inlineBoxFragments: placer.fragments
    )
  }

  /// The line's items as pieces in text order, with an empty piece for
  /// each box whose edges are on the line but that has nothing else there.
  private func pieces(of items: [TextItem], on fitted: FittedLine, lineLevels: [UInt8])
    -> [LinePiece]
  {
    var pieces = items.map {
      LinePiece(
        item: $0, position: $0.range.lowerBound, spanIndex: $0.spanIndex, level: $0.level,
        boxes: tree.spanBoxes[$0.spanIndex])
    }
    let line = fitted.range
    for box in tree.innermostFirst {
      let starts = tree.startsOnLine(box, line: line)
      guard starts || tree.endsOnLine(box, line: line),
        !pieces.contains(where: { $0.boxes.contains(box) })
      else { continue }

      let start = tree.scalarRanges[box].lowerBound
      let position =
        starts ? min(max(start, line.lowerBound), fitted.contentEnd) : fitted.contentEnd
      pieces.append(
        LinePiece(
          item: nil,
          position: position,
          spanIndex: tree.boxes[box].spans.lowerBound,
          level: level(at: position, line: line, lineLevels: lineLevels),
          boxes: tree.ancestors[box].union([box])
        ))
    }
    return pieces.sorted { $0.precedes($1) }
  }

  /// The level an empty piece takes: that of the character before it on
  /// the line, or after it at the line's start.
  private func level(at position: Int, line: Range<Int>, lineLevels: [UInt8]) -> UInt8 {
    if position > line.lowerBound {
      return lineLevels[position - 1 - line.lowerBound]
    }
    return lineLevels.first ?? baseLevel
  }

  /// The spans with text on the line. A line with nothing to draw (an
  /// empty line between two line feeds) still has the height of the font
  /// it is written in, so it counts the span its first character is from.
  /// An atomic inline's span is not text and is never counted.
  private func spanIndices(of fitted: FittedLine) -> Set<Int> {
    let text = session.text
    let counted = fitted.content.isEmpty ? fitted.range.prefix(1) : fitted.content
    return Set(counted.map { text.spanIndices[$0] }.filter { text.atomicInlines[$0] == nil })
  }
}
