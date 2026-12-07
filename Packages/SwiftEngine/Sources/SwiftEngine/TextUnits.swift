import Typesetting

/// The units a double-click and a triple-click select: a word, and a
/// paragraph (the text of one block container's lines).
extension PageText {
  /// The word at `position`, by Typesetting's word boundaries in its text
  /// node: a word that runs into the next text node ends at the node's end.
  func word(at position: TextPosition) -> ClosedRange<TextPosition> {
    let word = WordBoundaries.word(at: position.offset, in: text(of: position.node))
    return TextPosition(
      node: position.node, offset: word.lowerBound)...TextPosition(
        node: position.node, offset: word.upperBound)
  }

  /// The text of the block container whose line holds `position`: from the
  /// start of its first line's text to the end of its last's.
  func paragraph(at position: TextPosition) -> ClosedRange<TextPosition> {
    let holding = index.lines.first { line in
      line.texts.contains { text in
        text.fragment.node == position.node
          && text.fragment.sourceRange.lowerBound <= position.offset
          && position.offset <= text.fragment.sourceRange.upperBound
      }
    }
    guard let block = holding?.block else { return position...position }
    let lines = index.lines.filter { $0.block == block }
    let texts = lines.flatMap(\.texts).map(\.fragment)
    let starts = texts.map { TextPosition(node: $0.node, offset: $0.sourceRange.lowerBound) }
    let ends = texts.map { TextPosition(node: $0.node, offset: $0.sourceRange.upperBound) }
    guard let start = starts.min(), let end = ends.max() else { return position...position }
    return start...end
  }
}
