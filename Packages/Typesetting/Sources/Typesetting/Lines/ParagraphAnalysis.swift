/// What `ParagraphTypesetter` works out about a paragraph before it knows
/// the width: its text and fonts, bidirectional levels, items and their
/// widths, inline boxes, breaking styles, break opportunities, and the
/// items it shaped whole. Plain data, so it can be kept and shared.
struct ParagraphAnalysis: Sendable {
  let text: ParagraphText
  let fonts: [ResolvedFont?]
  let bidi: BidiText
  let itemizer: TextItemizer
  let advances: AdvanceTable
  let tree: InlineBoxTree
  let styles: BreakingStyles
  let opportunities: [LineBreakOpportunity]
  let shapedItems: [TextItem: [ShapedRun]]
  let baseLevel: UInt8
}
