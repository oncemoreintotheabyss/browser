import DOM

extension PageText {
  /// The text position a DOM boundary point names, when it is in laid-out
  /// text.
  func textPosition(for point: BoundaryPoint) -> TextPosition? {
    styledDocument.styledNode(for: point.node).map { TextPosition(node: $0, offset: point.offset) }
  }

  /// Where the caret before `position` goes: on the line whose fragment of
  /// its text node holds the offset, at that offset's caret position.
  func caret(at position: TextPosition) -> CaretRect? {
    for line in index.lines {
      for placed in line.texts where placed.fragment.node == position.node {
        let offsets = placed.fragment.sourceOffsets
        guard let first = offsets.first, let last = offsets.last,
          first <= position.offset, position.offset <= last,
          let index = offsets.lastIndex(where: { $0 <= position.offset }),
          placed.fragment.caretPositions.indices.contains(index)
        else { continue }

        return CaretRect(
          left: placed.origin.x + placed.fragment.caretPositions[index],
          top: line.rectangle.origin.y,
          height: line.rectangle.size.height)
      }
    }
    return nil
  }
}
