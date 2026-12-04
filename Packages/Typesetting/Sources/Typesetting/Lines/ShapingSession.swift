/// The shaping done for one paragraph, remembered while that paragraph is
/// being broken into lines.
///
/// Breaking a paragraph shapes it twice: once whole, to learn how wide
/// each piece of text is, and once per line, because a line that ends
/// inside an item needs that item's two halves shaped apart. An item that
/// lands whole on one line, which is most of them, is shaped once and
/// found here the second time.
final class ShapingSession {
  let text: ParagraphText
  private let shaper: any RunShaping
  private let fonts: [ResolvedFont?]
  private var shaped: [TextItem: [ShapedRun]] = [:]

  init(text: ParagraphText, fonts: [ResolvedFont?], shaper: any RunShaping) {
    self.text = text
    self.fonts = fonts
    self.shaper = shaper
  }

  /// The glyph runs of an item, in drawing order, with ranges and clusters
  /// as UTF-16 offsets into the paragraph's text. Empty when the item's
  /// font cannot be found, and for an atomic inline.
  func runs(of item: TextItem) -> [ShapedRun] {
    if let known = shaped[item] {
      return known
    }
    let runs = shape(item)
    shaped[item] = runs
    return runs
  }

  private func shape(_ item: TextItem) -> [ShapedRun] {
    guard let font = fonts[item.spanIndex], text.atomicInlines[item.spanIndex] == nil else {
      return []
    }

    let start = text.offsets[item.range.lowerBound]
    let runs = shaper.shape(text.string(in: item.range), font: font, direction: item.direction)
    let wordSpacing = text.spans[item.spanIndex].wordSpacing
    return runs.map { run in
      var moved = run
      moved.range = (run.range.lowerBound + start)..<(run.range.upperBound + start)
      moved.glyphs = run.glyphs.map { glyph in
        var glyph = glyph
        glyph.cluster += start
        return glyph
      }
      return WordSpacing.applied(to: moved, spacing: wordSpacing, text: text)
    }
  }

  /// The metrics of a span's first available font.
  func metrics(ofSpan spanIndex: Int) -> FontMetrics? {
    fonts[spanIndex].flatMap { shaper.metrics(of: $0) }
  }
}
