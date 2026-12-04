/// The intrinsic widths of a paragraph, which shrink-to-fit and table
/// layout ask for, <https://drafts.csswg.org/css-sizing-3/#intrinsic-sizes>.
extension TextMeasuring {
  /// The width of the paragraph's widest line when it breaks only where it
  /// must: its max-content inline size.
  public func maxContentWidth(of paragraph: Paragraph) -> Double {
    widestLine(of: paragraph, availableWidth: .infinity)
  }

  /// The width of the paragraph's widest line when it breaks at every
  /// opportunity it has: its min-content inline size. `overflow-wrap:
  /// break-word` adds no opportunities here and `anywhere` does, as CSS
  /// Text says.
  public func minContentWidth(of paragraph: Paragraph) -> Double {
    var measured = paragraph
    if measured.style.overflowWrap == .breakWord {
      measured.style.overflowWrap = .normal
    }
    for index in measured.inlineBoxes.indices
    where measured.inlineBoxes[index].overflowWrap == .breakWord {
      measured.inlineBoxes[index].overflowWrap = .normal
    }
    return widestLine(of: measured, availableWidth: 0)
  }

  private func widestLine(of paragraph: Paragraph, availableWidth: Double) -> Double {
    lines(of: paragraph, availableWidth: availableWidth).map(\.width).max() ?? 0
  }
}
