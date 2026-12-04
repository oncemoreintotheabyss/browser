/// Phase II of white space processing for one line: what goes at its start
/// and end.
///
/// [CSS Text 3, section 4.1.2](https://drafts.csswg.org/css-text-3/#white-space-phase-2):
/// "As each line is laid out,
///
/// 1. A sequence of collapsible spaces at the beginning of a line is
///    removed.
/// 2. [tabs, see ``InlineWidths/tabWidth(at:style:)``]
/// 3. A sequence of collapsible spaces at the end of a line is removed [...].
/// 4. If there remains any sequence of white space [...] at the end of a
///    line [...]: If white-space is set to pre-wrap, the UA must
///    (unconditionally) hang this sequence, unless the sequence is followed
///    by a forced line break, in which case it must conditionally hang the
///    sequence instead."
///
/// Inline box boundaries do not stop a sequence: the spaces are found by
/// looking through the starts and ends of inline boxes.
struct LineTrimming {
  let measurer: StyledTextMeasurer

  /// The line's items with collapsible spaces removed from both ends, and
  /// the width of preserved spaces that hang at its end.
  func trimmed(_ line: InlineLine) -> (items: [InlineItem], hangingWidth: Double) {
    var items = line.items
    trimStart(&items)
    let hangingWidth = trimEnd(&items)
    return (items, hangingWidth)
  }

  private func trimStart(_ items: inout [InlineItem]) {
    var index = items.startIndex
    while index < items.endIndex {
      switch items[index] {
      case .absolute, .end, .float, .start:
        index += 1
      case .text(let segment) where segment.spacesCollapse:
        let text = TextSegmenter.removingLeadingSpaces(segment.text)
        if text.isEmpty {
          items.remove(at: index)
          continue
        }
        if text != segment.text {
          items[index] = .text(remeasured(segment, text: text))
        }
        return
      case .atomic, .forcedBreak, .tab, .text:
        return
      }
    }
  }

  /// Removes collapsible spaces from the end, and answers the width of
  /// preserved spaces that hang.
  private func trimEnd(_ items: inout [InlineItem]) -> Double {
    var index = items.endIndex - 1
    while index >= items.startIndex {
      switch items[index] {
      case .absolute, .end, .float, .forcedBreak, .start:
        index -= 1
      case .text(let segment) where segment.spacesCollapse:
        let text = TextSegmenter.removingTrailingSpaces(segment.text)
        if text.isEmpty {
          items.remove(at: index)
          index -= 1
          continue
        }
        if text != segment.text {
          items[index] = .text(remeasured(segment, text: text))
        }
        return 0
      case .text(let segment):
        return segment.trailingSpacesHang ? segment.trailingSpaceWidth : 0
      case .atomic, .tab:
        return 0
      }
    }
    return 0
  }

  private func remeasured(_ segment: TextSegment, text: String) -> TextSegment {
    TextSegmenter(measurer: measurer, node: segment.node, style: segment.style)
      .segment(text, breaksAfter: segment.breaksAfter)
  }
}
