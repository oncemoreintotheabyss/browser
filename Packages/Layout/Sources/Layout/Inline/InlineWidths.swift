import StyleOutput

/// How much room each inline item takes on a line.
struct InlineWidths {
  let content: InlineContent
  let measurer: StyledTextMeasurer

  /// The width of `item` when it starts `start` from the start of the line.
  func width(of item: InlineItem, at start: Double) -> Double {
    switch item {
    case .text(let segment): segment.width
    case .tab(let tab): tabWidth(at: start, style: tab.style)
    case .start(let index): content.boxes[index].startWidth
    case .end(let index): content.boxes[index].endWidth
    case .atomic(let index): content.atomics[index].outerWidth
    case .absolute, .float, .forcedBreak: 0
    }
  }

  /// The width of a preserved tab that starts `start` from the start of the
  /// line.
  ///
  /// [CSS Text 3, section 4.1.2](https://drafts.csswg.org/css-text-3/#white-space-phase-2):
  /// "each preserved tab is rendered as a horizontal shift that lines up the
  /// start edge of the next glyph with the next tab stop. If this distance
  /// is less than 0.5ch, then the subsequent tab stop is used instead. Tab
  /// stops occur at points that are multiples of the tab size from the
  /// starting content edge of the preserved tab's nearest block container
  /// ancestor." The tab size is `tab-size`'s initial value, 8 spaces: the
  /// computed style has no `tab-size` yet. Lines start at the content edge
  /// until floats exist, so `start` is measured from it.
  func tabWidth(at start: Double, style: ComputedStyle) -> Double {
    let size = 8 * measurer.width(of: " ", in: style)
    guard size > 0 else { return 0 }
    let halfCharacter = measurer.width(of: "0", in: style) / 2
    var stop = ((start / size).rounded(.down) + 1) * size
    if stop - start < halfCharacter {
      stop += size
    }
    return stop - start
  }
}
