/// Breaks a paragraph into lines of positioned glyph runs.
///
/// The steps, in order: resolve each span's font; resolve bidirectional
/// embedding levels; find where lines may break; split the text into
/// items and shape them to learn their widths; choose where lines end;
/// and for each line, reorder its items for display and place their runs.
///
/// Everything that knows a font is behind `fontResolver` and `shaper`, so
/// the same steps serve CoreText and the fixed-width fake.
struct ParagraphTypesetter {
  let fontResolver: any FontResolving
  let shaper: any RunShaping

  /// The paragraph's lines for a width, top to bottom. Empty for a
  /// paragraph with no text.
  func lines(of paragraph: Paragraph, availableWidth: Double) -> [TextLine] {
    let text = ParagraphText(spans: paragraph.spans)
    guard !text.scalars.isEmpty || !paragraph.inlineBoxes.isEmpty else { return [] }

    let fonts = paragraph.spans.map { fontResolver.resolve($0.font) }
    let session = ShapingSession(text: text, fonts: fonts, shaper: shaper)
    let bidi = BidiText(scalars: text.scalars, baseDirection: paragraph.style.direction)
    let itemizer = TextItemizer(text: text)
    let items = itemizer.items(in: text.scalars.indices, levels: bidi.levels)
    let advances = AdvanceTable(session: session, items: items)
    let tree = InlineBoxTree(boxes: paragraph.inlineBoxes, text: text)
    let styles = BreakingStyles(paragraphStyle: paragraph.style, tree: tree, text: text)

    let fitter = LineFitter(
      text: text,
      styles: styles,
      opportunities: BreakOpportunityFinder(styles: styles).opportunities(in: text),
      advances: advances,
      session: session,
      tree: tree,
      availableWidth: availableWidth
    )
    let builder = LineBuilder(
      session: session,
      itemizer: itemizer,
      bidi: bidi,
      advances: advances,
      tree: tree,
      baseLevel: paragraph.style.direction == .rightToLeft ? 1 : 0
    )
    return fitter.lines().map { builder.line(for: $0) }
  }
}
