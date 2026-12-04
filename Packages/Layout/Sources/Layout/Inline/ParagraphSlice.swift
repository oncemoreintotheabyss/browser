import Typesetting

/// The part of an inline formatting context's paragraph from some offset to
/// its end, as a paragraph of its own: what is left to put in lines once
/// the lines above are done.
///
/// Typesetting breaks a paragraph at one width. Beside floats each line may
/// have its own, so once a line's width differs from the one the lines were
/// broken at, what is left is broken again from the start of that line.
struct ParagraphSlice {
  /// The paragraph from the offset on.
  var paragraph: Paragraph

  /// The offset into the whole paragraph's text where this one starts.
  var start: Int

  /// The index in the whole paragraph of this one's first span.
  var firstSpan: Int

  /// The index in the whole paragraph of each of this one's inline boxes.
  var boxes: [Int]

  /// The slice of `content`'s paragraph from `start`, which is where a line
  /// starts.
  ///
  /// A span that `start` falls inside is cut. A box that ended before is
  /// left out; one that started before keeps no start edge, which went on
  /// an earlier line.
  init(of content: InlineContent, from start: Int) {
    self.start = start
    let whole = content.paragraph
    let first =
      content.spanStarts.indices.first { index in
        content.end(ofSpan: index) > start
          || (content.spanStarts[index] >= start && content.end(ofSpan: index) == start)
      } ?? whole.spans.count
    firstSpan = first
    var spans = Array(whole.spans[first...])
    let cut = first < whole.spans.count ? start - content.spanStarts[first] : 0
    if cut > 0 {
      spans[0].text = String(decoding: spans[0].text.utf16.dropFirst(cut), as: UTF16.self)
    }
    var inlineBoxes: [InlineBox] = []
    boxes = []
    for (index, box) in whole.inlineBoxes.enumerated() where box.spans.upperBound > first {
      var sliced = box
      let lower = max(box.spans.lowerBound, first)
      sliced.spans = (lower - first)..<(box.spans.upperBound - first)
      if box.spans.lowerBound < first || (box.spans.lowerBound == first && cut > 0) {
        sliced.startEdge = 0
      }
      inlineBoxes.append(sliced)
      boxes.append(index)
    }
    paragraph = Paragraph(spans: spans, inlineBoxes: inlineBoxes, style: whole.style)
  }

  /// A line of this slice in the whole paragraph's terms: its offsets,
  /// span indices, and box indices.
  func inWhole(_ line: TextLine) -> TextLine {
    var line = line
    line.range = (line.range.lowerBound + start)..<(line.range.upperBound + start)
    for index in line.runs.indices {
      line.runs[index].spanIndex += firstSpan
      var run = line.runs[index].run
      run.range = (run.range.lowerBound + start)..<(run.range.upperBound + start)
      for glyph in run.glyphs.indices {
        run.glyphs[glyph].cluster += start
      }
      line.runs[index].run = run
    }
    for index in line.atomicInlines.indices {
      line.atomicInlines[index].spanIndex += firstSpan
    }
    for index in line.inlineBoxFragments.indices {
      line.inlineBoxFragments[index].boxIndex = boxes[line.inlineBoxFragments[index].boxIndex]
    }
    return line
  }
}

/// Lines of an inline formatting context, broken by Typesetting, one at a
/// time, each at its own width.
///
/// Lines broken at one width are kept, so that a paragraph whose lines all
/// have the same width is broken once.
struct LineSource {
  let content: InlineContent
  let measurer: any TextMeasuring

  private var width = -1.0
  private var lines: [TextLine] = []

  init(content: InlineContent, measurer: any TextMeasuring) {
    self.content = content
    self.measurer = measurer
  }

  /// The line that starts at `start` when it is `width` wide, or nil when
  /// nothing is left.
  mutating func line(from start: Int, width: Double) -> TextLine? {
    if width == self.width, let line = lines.first(where: { $0.range.lowerBound == start }) {
      return line
    }
    let slice = ParagraphSlice(of: content, from: start)
    guard !slice.paragraph.spans.isEmpty else { return nil }
    self.width = width
    lines = measurer.lines(of: slice.paragraph, availableWidth: width).map(slice.inWhole)
    return lines.first
  }
}
