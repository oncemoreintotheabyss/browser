import StyleOutput
import Typesetting

/// One thing on a line that is not an inline box: text, a tab, an atomic
/// inline, or a static position, with the inline box it is directly in.
struct LineLeaf {
  var item: PlacedItem

  /// The innermost inline box it is in, or nil for none.
  var box: Int?

  /// Where it is in the paragraph's text, for putting things that start
  /// at the same place in order.
  var offset: Int

  /// For text, the paragraph's text it holds.
  var range: Range<Int> = 0..<0

  /// For text, its embedding level from the bidirectional algorithm.
  var level: UInt8 = 0
}

/// Reads the text, tabs, atomic inlines, and hanging spaces off a line that
/// Typesetting broke.
struct LineLeaves {
  let content: InlineContent
  let measurer: StyledTextMeasurer

  /// The paragraph's text, in UTF-16 code units.
  let text: [UInt16]

  /// The leaves of `line`, left to right, and the width of preserved spaces
  /// hanging at its end, which are in the last text's width.
  func leaves(of line: TextLine) -> (leaves: [LineLeaf], hangingWidth: Double) {
    var leaves = texts(of: line)
    leaves += tabs(of: line, after: leaves)
    leaves += line.atomicInlines.compactMap { atomic in
      guard case .atomic(let index) = content.sources[atomic.spanIndex] else { return nil }
      return LineLeaf(
        item: .atomic(index: index, left: atomic.offset),
        box: content.box(holdingSpan: atomic.spanIndex),
        offset: content.spanStarts[atomic.spanIndex]
      )
    }
    let hangingWidth = appendHangingSpaces(of: line, to: &leaves)
    leaves.sort { ($0.item.left, $0.offset) < ($1.item.left, $1.offset) }
    return (leaves, hangingWidth)
  }

  /// The line's runs as text, a run joined to the one before it when both
  /// are from the same text node, at the same bidi level, and touch.
  private func texts(of line: TextLine) -> [LineLeaf] {
    var leaves: [LineLeaf] = []
    for run in line.runs {
      guard case .text(let node, let style) = content.sources[run.spanIndex] else { continue }
      let range = run.run.range
      if var last = leaves.last, case .text(var previous) = last.item, previous.node == node,
        last.level == run.bidiLevel, last.range.upperBound == range.lowerBound,
        abs(previous.left + previous.width - run.offset) < 0.001
      {
        // The run starts where the one before ends, so its first position
        // is that one's last.
        let shift = run.offset - previous.left
        previous.caretPositions += CaretPositions.of(run.run).dropFirst().map { $0 + shift }
        previous.text += string(range)
        previous.width += run.run.advance
        previous.range = previous.range.lowerBound..<range.upperBound
        last.item = .text(previous)
        last.range = last.range.lowerBound..<range.upperBound
        leaves[leaves.count - 1] = last
        continue
      }
      let placed = PlacedText(
        node: node, style: style, text: string(range), left: run.offset, width: run.run.advance,
        range: range, level: run.bidiLevel, caretPositions: CaretPositions.of(run.run))
      leaves.append(
        LineLeaf(
          item: .text(placed),
          box: content.box(holdingSpan: run.spanIndex),
          offset: range.lowerBound,
          range: range,
          level: run.bidiLevel
        ))
    }
    return leaves
  }

  /// A preserved tab is not in the runs: Typesetting moves what follows it
  /// to the next tab stop. Each is a text fragment of its own, `"\t"`,
  /// from where the text before it ends to that stop.
  private func tabs(of line: TextLine, after texts: [LineLeaf]) -> [LineLeaf] {
    var tabs: [LineLeaf] = []
    for offset in line.range where text[offset] == 0x09 {
      guard let span = content.span(at: offset),
        case .text(let node, let style) = content.sources[span]
      else { continue }
      let before = (texts + tabs).last { $0.range.upperBound == offset }
      let left = before.map { $0.item.left + width(of: $0.item) } ?? 0
      let width = tabWidth(at: left, style: style)
      let placed = PlacedText(
        node: node, style: style, text: "\t", left: left, width: width,
        range: offset..<(offset + 1), caretPositions: [0, width])
      tabs.append(
        LineLeaf(
          item: .text(placed), box: content.box(holdingSpan: span), offset: offset,
          range: offset..<(offset + 1)))
    }
    return tabs
  }

  /// Preserved spaces that hang at the end of the line (`pre-wrap`) are
  /// drawn, so they go at the end of the text before them; collapsible
  /// ones are removed (CSS Text 3, section 4.1.2), as Typesetting already
  /// left them out. Answers the width of the preserved ones.
  private func appendHangingSpaces(of line: TextLine, to leaves: inout [LineLeaf]) -> Double {
    guard line.trailingWhitespaceWidth > 0 else { return 0 }
    let contentEnd = leaves.map(\.range.upperBound).max() ?? line.range.lowerBound
    let hanging = (contentEnd..<line.range.upperBound).filter { text[$0] == 0x20 }
    guard let first = hanging.first, let span = content.span(at: first),
      case .text(let node, let style) = content.sources[span],
      !WhiteSpace.collapsesSpaces(style.whiteSpaceCollapse)
    else { return 0 }
    let spaces = String(repeating: " ", count: hanging.count)
    let width = line.trailingWhitespaceWidth
    let positions = CaretPositions.evenlySpaced(count: hanging.count, width: width)
    let range = first..<(first + hanging.count)
    if let index = leaves.lastIndex(where: { $0.range.upperBound == first }),
      case .text(var previous) = leaves[index].item
    {
      let shift = previous.width
      previous.caretPositions += positions.dropFirst().map { $0 + shift }
      previous.text += spaces
      previous.width += width
      previous.range = previous.range.lowerBound..<range.upperBound
      leaves[index].item = .text(previous)
      return width
    }
    let placed = PlacedText(
      node: node, style: style, text: spaces, left: line.width, width: width, range: range,
      caretPositions: positions)
    leaves.append(
      LineLeaf(
        item: .text(placed), box: content.box(holdingSpan: span), offset: first,
        range: first..<(first + hanging.count)))
    return width
  }

  private func string(_ range: Range<Int>) -> String {
    String(decoding: text[range], as: UTF16.self)
  }

  private func width(of item: PlacedItem) -> Double {
    switch item {
    case .text(let text): text.width
    case .absolute, .atomic, .inline: 0
    }
  }

  /// The width of a preserved tab that starts `start` from the start of the
  /// line, by Typesetting's rule, to give its fragment a width.
  ///
  /// [CSS Text 3, section 4.2](https://drafts.csswg.org/css-text-3/#tab-size-property):
  /// "each preserved tab is rendered as a horizontal shift that lines up the
  /// start edge of the next glyph with the next tab stop. If this distance
  /// is less than 0.5ch, then the subsequent tab stop is used instead." The
  /// interval is Typesetting's: `tab-size` as a length, or that many spaces
  /// with their letter and word spacing.
  private func tabWidth(at start: Double, style: ComputedStyle) -> Double {
    let size =
      switch style.tabSize {
      case .length(let pixels): pixels
      case .number(let spaces):
        spaces * (measurer.width(of: " ", in: style) + style.letterSpacing + style.wordSpacing)
      }
    guard size > 0 else { return 0 }
    let halfCharacter = measurer.width(of: "0", in: style) / 2
    var stop = ((start / size).rounded(.down) + 1) * size
    if stop - start < halfCharacter {
      stop += size
    }
    return stop - start
  }
}
