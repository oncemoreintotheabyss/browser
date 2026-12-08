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
  private var tabStops: [Int: TabStops] = [:]

  /// - Parameter shaped: Items already shaped, from an earlier session for
  ///   the same text and fonts.
  init(
    text: ParagraphText,
    fonts: [ResolvedFont?],
    shaper: any RunShaping,
    shaped: [TextItem: [ShapedRun]] = [:]
  ) {
    self.text = text
    self.fonts = fonts
    self.shaper = shaper
    self.shaped = shaped
  }

  /// The items shaped so far.
  var shapedItems: [TextItem: [ShapedRun]] { shaped }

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
    let span = text.spans[item.spanIndex]
    // CSS Text 3 §7.2: no optional ligatures across letter spacing, unless
    // `font-feature-settings` asks for them, which comes later and wins.
    let features =
      (span.letterSpacing == 0 ? [] : FontFeature.optionalLigaturesOff) + span.fontFeatures
    let runs = shaper.shape(
      text.string(in: item.range), font: font, direction: item.direction, features: features)
    let wordSpacing = span.wordSpacing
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

  /// The tab stops of a span's tabs.
  func tabStops(ofSpan spanIndex: Int) -> TabStops {
    if let known = tabStops[spanIndex] {
      return known
    }
    let span = text.spans[spanIndex]
    let space = advance(of: " ", spanIndex: spanIndex)
    let interval =
      switch span.tabSize {
      case .length(let length): length
      case .spaces(let count): count * (space + span.letterSpacing + span.wordSpacing)
      }
    let stops = TabStops(interval: interval, zeroAdvance: advance(of: "0", spanIndex: spanIndex))
    tabStops[spanIndex] = stops
    return stops
  }

  private func advance(of string: String, spanIndex: Int) -> Double {
    guard let font = fonts[spanIndex] else { return 0 }
    return shaper.shape(string, font: font, direction: .leftToRight).map(\.advance).reduce(0, +)
  }

  /// The metrics of a span's first available font.
  func metrics(ofSpan spanIndex: Int) -> FontMetrics? {
    fonts[spanIndex].flatMap { shaper.metrics(of: $0) }
  }
}
