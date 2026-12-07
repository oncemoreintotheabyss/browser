import DOM
import EngineInterface

/// Find in page: the matches are searched in the shown rendering's text,
/// and the current one becomes the selection, which Paint highlights, and
/// is scrolled to a third of the way down the viewport.
extension SwiftPage {
  func find(_ text: String, direction: FindDirection) async -> FindResult {
    guard let pageText = rendered?.text else { return .none }

    let isSameSearch = text == findText && findResult != .none
    let current = isSameSearch ? findResult.currentMatch : nil
    let matches = pageText.matches(of: text)
    findText = text
    findResult = FindResult.moving(from: current, matchCount: matches.count, direction: direction)
    guard let index = findResult.currentMatch else {
      endFind()
      return findResult
    }

    show(matches[index], in: pageText)
    return findResult
  }

  func endFind() {
    if findSelection != nil, findSelection == selection {
      clearSelection()
    }
    findText = ""
    findResult = .none
    findSelection = nil
  }

  private func show(_ match: TextMatch, in pageText: PageText) {
    let start = TextPosition(node: match.node, offset: match.range.lowerBound)
    let end = TextPosition(node: match.node, offset: match.range.upperBound)
    let found = Selection(
      anchor: pageText.boundaryPoint(for: start), focus: pageText.boundaryPoint(for: end))
    findSelection = found
    select(found)
    scroll(to: match.top - viewport.size.height / 3)
  }
}
