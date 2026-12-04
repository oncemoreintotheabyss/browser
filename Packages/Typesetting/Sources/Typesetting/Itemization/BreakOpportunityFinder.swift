/// Where a paragraph's lines may break: the Unicode Line Breaking
/// Algorithm as CSS Text tailors it with `white-space`, `word-break`, and
/// `line-break`, <https://drafts.csswg.org/css-text-4/#line-breaking>.
///
/// `overflow-wrap` is not here. It does not add break opportunities; it
/// says what to do when there are none, which is the line fitter's
/// business.
struct BreakOpportunityFinder {
  let style: ParagraphStyle

  /// What may happen before each scalar, and at the end of the text: one
  /// more entry than there are scalars. A forced break stays forced in
  /// every style.
  func opportunities(in text: ParagraphText) -> [LineBreakOpportunity] {
    var analysis = LineBreakAnalysis()
    analysis.unitBuilder.treatsConditionalStartersAsNonstarters = style.lineBreak == .strict
    analysis.unitBuilder.wordBreak = style.wordBreak
    analysis.unitBuilder.atomicInlines = Set(
      text.scalars.indices.filter { text.atomicInline(at: $0) != nil })
    var opportunities = analysis.opportunities(in: text.scalars)

    for index in opportunities.indices where opportunities[index] != .mandatory {
      if !style.whiteSpace.wraps {
        opportunities[index] = .prohibited
      } else if style.lineBreak == .anywhere, index > 0, index < text.scalars.count {
        opportunities[index] = text.startsCharacter[index] ? .allowed : .prohibited
      }
    }
    return opportunities
  }
}
