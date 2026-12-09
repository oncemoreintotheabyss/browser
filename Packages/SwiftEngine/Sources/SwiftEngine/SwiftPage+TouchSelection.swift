import DOM
import DisplayList

/// Selecting with touch: a long press selects a word, and a handle at each
/// end of the selection moves that end while the other stays.
extension SwiftPage {
  /// Selects the word at `point`, as a long press does.
  func selectWord(at point: Point) {
    pressSelection(at: point, clickCount: 2, extending: false)
  }

  /// Where the selection's handles go, start and end in document order, or
  /// nil when nothing is selected.
  var selectionEnds: (start: CaretRect, end: CaretRect)? {
    guard let text = rendered?.text, let ends = orderedSelectionEnds(in: text),
      let start = text.caret(at: ends.start), let end = text.caret(at: ends.end)
    else { return nil }
    return (start, end)
  }

  /// Moves one end of the selection to the text position nearest `point`,
  /// keeping the other.
  func moveSelectionEnd(_ end: SelectionEnd, to point: Point) {
    guard let text = rendered?.text, let ends = orderedSelectionEnds(in: text),
      let moved = text.position(at: point)
    else { return }

    let kept = end == .start ? ends.end : ends.start
    select(Selection(anchor: text.boundaryPoint(for: kept), focus: text.boundaryPoint(for: moved)))
  }

  /// The selection's ends as text positions, the earlier first, when it is
  /// not collapsed.
  private func orderedSelectionEnds(in text: PageText) -> (start: TextPosition, end: TextPosition)?
  {
    guard let selection, !selection.isCollapsed,
      let anchor = text.textPosition(for: selection.anchor),
      let focus = text.textPosition(for: selection.focus)
    else { return nil }
    return anchor < focus ? (anchor, focus) : (focus, anchor)
  }
}
