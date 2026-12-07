/// Breaks a paragraph into lines of positioned glyph runs.
///
/// The steps, in order: resolve each span's font; resolve bidirectional
/// embedding levels; find where lines may break; split the text into
/// items and shape them to learn their widths; choose where lines end;
/// and for each line, reorder its items for display and place their runs.
/// Everything up to choosing where lines end is the same at every width,
/// and is kept in a `ParagraphAnalysis` that a measurer may reuse.
///
/// Everything that knows a font is behind `fontResolver` and `shaper`, so
/// the same steps serve CoreText and the fixed-width fake.
struct ParagraphTypesetter {
  let fontResolver: any FontResolving
  let shaper: any RunShaping

  /// The paragraph's lines for a width, top to bottom. Empty for a
  /// paragraph with no text.
  func lines(of paragraph: Paragraph, availableWidth: Double) -> [TextLine] {
    guard let analysis = analysis(of: paragraph) else { return [] }
    return lines(of: analysis, availableWidth: availableWidth)
  }

  /// The work of breaking a paragraph that does not depend on the width,
  /// or nil for a paragraph with no text.
  func analysis(of paragraph: Paragraph) -> ParagraphAnalysis? {
    let text = ParagraphText(spans: paragraph.spans)
    guard !text.scalars.isEmpty || !paragraph.inlineBoxes.isEmpty else { return nil }

    let fonts = paragraph.spans.map { fontResolver.resolve($0.font) }
    let session = ShapingSession(text: text, fonts: fonts, shaper: shaper)
    let bidi = BidiText(scalars: text.scalars, baseDirection: paragraph.style.direction)
    let itemizer = TextItemizer(text: text)
    let items = itemizer.items(in: text.scalars.indices, levels: bidi.levels)
    let advances = AdvanceTable(session: session, items: items)
    let tree = InlineBoxTree(boxes: paragraph.inlineBoxes, text: text)
    let styles = BreakingStyles(paragraphStyle: paragraph.style, tree: tree, text: text)
    return ParagraphAnalysis(
      text: text,
      fonts: fonts,
      bidi: bidi,
      itemizer: itemizer,
      advances: advances,
      tree: tree,
      styles: styles,
      opportunities: BreakOpportunityFinder(styles: styles).opportunities(in: text),
      shapedItems: session.shapedItems,
      baseLevel: paragraph.style.direction == .rightToLeft ? 1 : 0
    )
  }

  /// An analyzed paragraph's lines for a width, top to bottom.
  func lines(of analysis: ParagraphAnalysis, availableWidth: Double) -> [TextLine] {
    let session = ShapingSession(
      text: analysis.text, fonts: analysis.fonts, shaper: shaper, shaped: analysis.shapedItems)
    let fitter = LineFitter(
      text: analysis.text,
      styles: analysis.styles,
      opportunities: analysis.opportunities,
      advances: analysis.advances,
      session: session,
      tree: analysis.tree,
      availableWidth: availableWidth
    )
    let builder = LineBuilder(
      session: session,
      itemizer: analysis.itemizer,
      bidi: analysis.bidi,
      advances: analysis.advances,
      tree: analysis.tree,
      baseLevel: analysis.baseLevel
    )
    return fitter.lines().map { builder.line(for: $0) }
  }
}
