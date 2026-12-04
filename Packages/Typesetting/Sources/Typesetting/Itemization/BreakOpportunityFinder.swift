/// Where a paragraph's lines may break: the Unicode Line Breaking
/// Algorithm as CSS Text tailors it with `white-space`, `word-break`, and
/// `line-break`, <https://drafts.csswg.org/css-text-4/#line-breaking>,
/// each as the paragraph or the inline box sets it (``BreakingStyles``).
///
/// `overflow-wrap` is not here. It does not add break opportunities; it
/// says what to do when there are none, which is the line fitter's
/// business.
struct BreakOpportunityFinder {
  let styles: BreakingStyles

  /// What may happen before each scalar, and at the end of the text: one
  /// more entry than there are scalars. A forced break stays forced in
  /// every style.
  func opportunities(in text: ParagraphText) -> [LineBreakOpportunity] {
    let characterStyles = text.scalars.indices.map { styles.style(ofScalar: $0) }
    var analysis = LineBreakAnalysis()
    analysis.unitBuilder.conditionalStartersAreNonstarters = characterStyles.map {
      $0.lineBreak == .strict
    }
    analysis.unitBuilder.wordBreaks = characterStyles.map(\.wordBreak)
    analysis.unitBuilder.atomicInlines = Set(
      text.scalars.indices.filter { text.atomicInline(at: $0) != nil })
    var opportunities = analysis.opportunities(in: text.scalars)
    let words = DictionaryWordBreaks.boundaries(
      in: text.scalars, offsets: text.offsets, codeUnits: text.codeUnits)
    for index in words where opportunities[index] == .prohibited && text.startsCharacter[index] {
      opportunities[index] = .allowed
    }

    for index in text.scalars.indices.dropFirst() where opportunities[index] != .mandatory {
      opportunities[index] = tailored(opportunities[index], before: index, in: text)
    }
    return opportunities
  }

  /// `white-space` and `line-break: anywhere` at one place. CSS Text 3
  /// §3, `break-spaces`: "A soft wrap opportunity exists after every
  /// preserved white space character and after every other space
  /// separator (including between adjacent spaces)"; it adds none before a
  /// forced break, which rule LB6 keeps.
  private func tailored(
    _ opportunity: LineBreakOpportunity, before index: Int, in text: ParagraphText
  )
    -> LineBreakOpportunity
  {
    let style = styles.style(before: index)
    guard style.whiteSpace.wraps else { return .prohibited }

    if style.lineBreak == .anywhere {
      return text.startsCharacter[index] ? .allowed : .prohibited
    }
    if style.whiteSpace == .breakSpaces, text.scalars[index - 1].isSpaceOrTab,
      text.startsCharacter[index], !text.scalars[index].lineBreakClass.isHardBreak
    {
      return .allowed
    }
    return opportunity
  }
}
