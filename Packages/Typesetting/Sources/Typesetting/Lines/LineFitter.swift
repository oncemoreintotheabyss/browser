/// Where one line of a paragraph starts and ends, in scalar indices.
struct FittedLine: Hashable {
  /// Everything on the line, including hanging white space and the
  /// character that forced the break.
  var range: Range<Int>

  /// Where the line's content ends: `range` without hanging white space
  /// and without the character that forced the break.
  var contentEnd: Int

  /// Where the hanging white space ends: `range` without the character
  /// that forced the break.
  var hangingEnd: Int

  /// Whether the line ended at a forced break.
  var isForced: Bool

  /// The scalars that are shaped and drawn.
  var content: Range<Int> { range.lowerBound..<contentEnd }
}

/// Chooses where lines break: the first-fit rule every browser uses. Each
/// line takes as much as fits in the available width and ends at the last
/// break opportunity before the text that does not.
struct LineFitter {
  let text: ParagraphText
  let styles: BreakingStyles

  /// What may happen before each scalar and at the end of the text.
  let opportunities: [LineBreakOpportunity]

  let advances: AdvanceTable

  /// For the tab stops.
  let session: ShapingSession

  /// The inline boxes, whose edges take width on the lines they are on.
  let tree: InlineBoxTree

  let availableWidth: Double

  /// The paragraph's lines, in order. Their ranges tile the text. A
  /// paragraph with no text has no lines, unless it has inline boxes: then
  /// it has one empty line, for their edges.
  func lines() -> [FittedLine] {
    guard !text.scalars.isEmpty || tree.boxes.isEmpty else {
      return [FittedLine(range: 0..<0, contentEnd: 0, hangingEnd: 0, isForced: false)]
    }
    var lines: [FittedLine] = []
    var start = 0
    while start < text.scalars.count {
      let line = nextLine(from: start)
      lines.append(line)
      start = line.range.upperBound
    }
    return lines
  }

  /// The line that starts at `start`: it ends at the last opportunity that
  /// fits, or at a forced break if one comes first.
  private func nextLine(from start: Int) -> FittedLine {
    var lastFitting: Int?
    for end in (start + 1)...text.scalars.count where opportunities[end] != .prohibited {
      let isForced = opportunities[end] == .mandatory
      let candidate = line(from: start, to: end, isForced: isForced && endsWithHardBreak(end))
      guard fits(candidate) else {
        return lastFitting.map { line(from: start, to: $0, isForced: false) }
          ?? emergencyLine(from: start, before: end)
          ?? candidate
      }
      if isForced {
        return candidate
      }
      lastFitting = end
    }
    return line(from: start, to: text.scalars.count, isForced: false)
  }

  private func fits(_ line: FittedLine) -> Bool {
    // A width that is not a number constrains nothing.
    !(width(of: line) > availableWidth + Self.tolerance)
  }

  /// How much wider than the available width a line may be and still fit. A
  /// box is often exactly as wide as its text, whose width was added up in
  /// another order, so rounding must not break the line.
  private static let tolerance = 1e-6

  /// The width of a line's content and edges. A tab ends at a stop that
  /// depends on where it starts, so the text between tabs is measured
  /// piece by piece; what follows a tab starts at the stop, with no letter
  /// spacing before it.
  private func width(of line: FittedLine) -> Double {
    let content = line.content
    guard text.containsTab(content) else {
      return advances.width(of: content) + tree.edgeWidth(ofLine: line.range)
    }
    var position = 0.0
    var start = content.lowerBound
    for tab in content where text.isTab(tab) {
      position += advances.width(of: start..<tab) + tree.edgeWidth(of: start..<(tab + 1))
      position = session.tabStops(ofSpan: text.spanIndices[tab]).end(ofTabAt: position)
      start = tab + 1
    }
    let rest = start..<line.range.upperBound
    return position + advances.width(of: start..<content.upperBound) + tree.edgeWidth(ofLine: rest)
  }

  /// `overflow-wrap`: when the first unbreakable stretch of a line does
  /// not fit, break it after the last character that does, and after the
  /// first character if none does. Only places whose style allows it
  /// count; nil when there are none.
  private func emergencyLine(from start: Int, before end: Int) -> FittedLine? {
    let breaks = ((start + 1)..<end).filter { index in
      let style = styles.style(before: index)
      return text.startsCharacter[index] && style.overflowWrap != .normal
        && style.whiteSpace.wraps
    }
    guard let first = breaks.first else { return nil }

    let fitting = breaks.last { fits(line(from: start, to: $0, isForced: false)) }
    return line(from: start, to: fitting ?? first, isForced: false)
  }

  /// The line from `start` to `end`, with its trailing break character and
  /// hanging white space found.
  private func line(from start: Int, to end: Int, isForced: Bool) -> FittedLine {
    var hangingEnd = end
    while hangingEnd > start, text.scalars[hangingEnd - 1].lineBreakClass.isHardBreak {
      hangingEnd -= 1
    }
    var contentEnd = hangingEnd
    while contentEnd > start, hangs(contentEnd - 1) {
      contentEnd -= 1
    }
    return FittedLine(
      range: start..<end, contentEnd: contentEnd, hangingEnd: hangingEnd, isForced: isForced)
  }

  private func endsWithHardBreak(_ end: Int) -> Bool {
    text.scalars[end - 1].lineBreakClass.isHardBreak
  }

  /// Whether the scalar at `index` may hang at the end of a line: a space
  /// or tab whose own `white-space` lets it.
  private func hangs(_ index: Int) -> Bool {
    text.scalars[index].isSpaceOrTab
      && styles.style(ofScalar: index).whiteSpace.hangsTrailingSpaces
  }
}
