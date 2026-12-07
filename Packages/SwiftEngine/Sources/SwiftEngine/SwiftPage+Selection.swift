import DOM
import DisplayList
import Paint

/// Selecting text with the pointer, Select All, and the text Copy takes.
///
/// The selection is the DOM's (`selection`); a press records where it
/// started and by what unit it grows (`selectionAnchor`), and each change
/// paints the page again with the selection highlighted, at most one paint
/// at a time, the latest selection winning.
extension SwiftPage {
  /// A press of the pointer at `point`, in the page's coordinates: the
  /// `clickCount`th of a run of clicks, extending the selection with Shift.
  func pressSelection(at point: Point, clickCount: Int, extending: Bool) {
    guard let text = rendered?.text, let position = text.position(at: point) else { return }
    let granularity = SelectionAnchor.Granularity(clickCount: clickCount)
    let unit = self.unit(granularity, at: position, in: text)
    if extending, let anchor = selectionAnchor {
      select(anchor.extended(to: unit), in: text)
      return
    }
    let anchor = SelectionAnchor(unit: unit, granularity: granularity)
    selectionAnchor = anchor
    select(anchor.extended(to: unit), in: text)
  }

  /// The pointer dragged to `point` while pressed: the focus follows it, by
  /// the unit the press selected by.
  func dragSelection(to point: Point) {
    guard let text = rendered?.text, let anchor = selectionAnchor,
      let position = text.position(at: point)
    else { return }
    select(anchor.extended(to: unit(anchor.granularity, at: position, in: text)), in: text)
  }

  /// Selects all of the document's text.
  func selectAll() {
    guard let text = rendered?.text, let all = text.selectAll() else { return }
    selectionAnchor = nil
    setSelection(all)
  }

  /// Selects `selection`, as find in page does with its current match.
  func select(_ selection: Selection) {
    selectionAnchor = nil
    setSelection(selection)
  }

  /// Drops the selection, as a new document does.
  func clearSelection() {
    selectionAnchor = nil
    setSelection(nil)
  }

  /// The selected text as plain text, for Copy: empty when nothing is
  /// selected.
  var selectedText: String {
    guard let text = rendered?.text, let selection else { return "" }
    return text.selectedText(text.highlightRanges(for: selection))
  }

  private func unit(
    _ granularity: SelectionAnchor.Granularity, at position: TextPosition, in text: PageText
  ) -> ClosedRange<TextPosition> {
    switch granularity {
    case .character: position...position
    case .word: text.word(at: position)
    case .paragraph: text.paragraph(at: position)
    }
  }

  private func select(_ ends: (anchor: TextPosition, focus: TextPosition), in text: PageText) {
    setSelection(
      Selection(
        anchor: text.boundaryPoint(for: ends.anchor), focus: text.boundaryPoint(for: ends.focus)))
  }

  private func setSelection(_ new: Selection?) {
    guard new != selection else { return }
    selection = new
    paintSelection()
  }

  /// Paints the shown rendering again with the selection, off the main
  /// actor; when that is done, paints again if the selection changed
  /// meanwhile.
  func paintSelection() {
    guard let rendered, !selectionPainter.isPainting else { return }
    let ranges = selection.map { rendered.text.highlightRanges(for: $0) } ?? [:]
    let highlight =
      ranges.isEmpty ? nil : TextSelectionHighlight(ranges: ranges, color: selectionColor)
    guard highlight != selectionPainter.shownHighlight else { return }
    selectionPainter.isPainting = true
    let shownCount = renderer.shownCount
    Task { [weak self] in
      let painted = await Self.paint(rendered, highlighting: highlight)
      guard let self else { return }
      selectionPainter.isPainting = false
      // Another rendering was shown meanwhile: paint that one instead.
      guard renderer.shownCount == shownCount else { return paintSelection() }
      selectionPainter.shownHighlight = highlight
      self.rendered = painted
      renderer.shownCount += 1
      bandImages.show(rendering: renderer.shownCount)
      paintSelection()
    }
  }

  @concurrent
  private static func paint(_ page: RenderedPage, highlighting highlight: TextSelectionHighlight?)
    async -> RenderedPage
  {
    TimingLog.measure("Paint of the selection") {
      page.painted(highlighting: highlight)
    }
  }
}

/// The display list's color, named apart from SwiftUI's `Color`, which
/// files that import both cannot otherwise tell apart (the module
/// `DisplayList` has a type of the same name).
typealias DisplayListColor = Color

/// Whether the selection is being painted, and what highlight the shown
/// rendering has.
struct SelectionPaintingState {
  var isPainting = false
  var shownHighlight: TextSelectionHighlight?
}
