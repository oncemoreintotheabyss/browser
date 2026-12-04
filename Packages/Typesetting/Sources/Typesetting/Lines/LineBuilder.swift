/// Turns a fitted line into what is drawn: its glyph runs, in drawing
/// order, each at its place.
struct LineBuilder {
  let session: ShapingSession
  let itemizer: TextItemizer
  let bidi: BidiText
  let advances: AdvanceTable

  func line(for fitted: FittedLine) -> TextLine {
    // Rule L1 looks at the whole line, hanging white space included; only
    // the content is shaped.
    let levels = Array(bidi.levels(ofLine: fitted.range).prefix(fitted.content.count))
    let items = itemizer.items(in: fitted.content, levels: levels)
    let order = BidiLineOrder.visualOrder(levels: items.map(\.level))

    var runs: [LineRun] = []
    var atomicInlines: [LineAtomicInline] = []
    var offset = 0.0
    for item in order.map({ items[$0] }) {
      if let atomicInline = session.text.atomicInlines[item.spanIndex] {
        atomicInlines.append(
          LineAtomicInline(
            atomicInline: atomicInline,
            spanIndex: item.spanIndex,
            offset: offset,
            bidiLevel: item.level
          ))
        offset += atomicInline.width
        continue
      }
      for run in session.runs(of: item) {
        runs.append(
          LineRun(run: run, offset: offset, spanIndex: item.spanIndex, bidiLevel: item.level))
        offset += run.advance
      }
    }

    let text = session.text
    let metrics = spanIndices(of: fitted).compactMap { session.metrics(ofSpan: $0) }
    return TextLine(
      range: text.codeUnitRange(of: fitted.range),
      runs: runs,
      width: offset,
      trailingWhitespaceWidth: advances.width(of: fitted.contentEnd..<fitted.hangingEnd),
      ascent: metrics.map(\.ascent).max() ?? 0,
      descent: metrics.map(\.descent).max() ?? 0,
      lineGap: metrics.map(\.lineGap).max() ?? 0,
      endsWithForcedBreak: fitted.isForced,
      atomicInlines: atomicInlines
    )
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
