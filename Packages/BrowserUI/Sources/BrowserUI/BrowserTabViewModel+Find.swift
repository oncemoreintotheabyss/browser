import EngineInterface

/// Find in page, through the tab's find bar.
extension BrowserTabViewModel {
  /// Shows the find bar, or puts the focus back in it.
  func showFindBar() {
    findBar.show()
  }

  /// Hides the find bar and removes the highlights from what shows.
  func hideFindBar() {
    findBar.hide()
    shownPage.endFind()
  }

  /// Finds `text` from the start, as typing in the find bar does.
  func find(_ text: String) async {
    findBar.text = text
    shownPage.endFind()
    await search(.forward)
  }

  /// Moves to the next match, showing the bar if it is hidden.
  func findNext() async {
    await step(.forward)
  }

  /// Moves to the previous match, showing the bar if it is hidden.
  func findPrevious() async {
    await step(.backward)
  }

  private func step(_ direction: FindDirection) async {
    if !findBar.isShown {
      findBar.show()
    }
    await search(direction)
  }

  private func search(_ direction: FindDirection) async {
    let text = findBar.text
    let searched = shownPage
    let result = await searched.find(text, direction: direction)
    guard findBar.text == text, searched === shownPage else { return }

    findBar.found(result)
  }
}
