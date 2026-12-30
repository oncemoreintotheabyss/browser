import WebURL

extension SwiftPage {
  /// The content view scrolled, by the user or by a request: notes where,
  /// in page units (the view's offset over the zoom), to save in the history
  /// entry when it is left.
  func scrollPositionDidChange(to position: Double) {
    scrollPosition = position / zoom
  }

  /// Where a new content view starts scrolled, in the view's units: where
  /// the last one was, so a tab shown again is where it was left.
  var contentViewScrollOffset: Double {
    scrollPosition * zoom
  }

  /// Asks the content view to scroll to `position`, limited to how far the
  /// shown page scrolls, and then to where its scroll snapping has it rest.
  func scroll(to position: Double, intent: PageSnapping.Intent = .absolute) {
    let contentHeight = rendered?.contentSize.height ?? 0
    let limited = min(max(0, position), max(0, contentHeight - shownViewportHeight))
    let rest = rendered?.snapping?.rest(from: scrollPosition, to: limited, intent: intent)
    scrollPosition = rest ?? limited
    scrollRequestCount += 1
    scrollRequest = ScrollRequest(position: scrollPosition * zoom, number: scrollRequestCount)
  }

  /// Scrolls as a key asks, from where the view is scrolled.
  func scroll(_ keyboardScroll: KeyboardScroll) {
    let target = keyboardScroll.position(from: scrollPosition, viewportHeight: shownViewportHeight)
    scroll(to: target, intent: keyboardScroll.snappingIntent)
  }

  /// The height of the viewport the shown rendering was made for.
  var shownViewportHeight: Double {
    renderer.shownViewport?.size.height ?? viewport?.size.height ?? 0
  }

  /// Scrolls a document that has just been shown: to the position saved in
  /// its entry when `restoring` (a reload, or back and forward), else to
  /// its URL's fragment, else to its initial scroll target, else to the
  /// top. This is the standard's "restore persisted state" with
  /// `scrollRestoration` at its default, `auto`, and then "scroll to the
  /// fragment".
  ///
  /// https://html.spec.whatwg.org/multipage/browsing-the-web.html#restore-persisted-user-state
  func scrollShownDocument(restoring: Bool) {
    renderer.startingScrollPosition = nil
    if restoring, let saved = history.current?.scrollPosition {
      return scroll(to: saved)
    }
    scroll(to: startingScrollPosition ?? 0)
    renderer.startingScrollPosition = scrollPosition
  }

  /// Where the shown document starts scrolled: at its URL's fragment, else
  /// at its initial scroll target; nil when it has neither.
  private var startingScrollPosition: Double? {
    indicatedScrollPosition() ?? rendered?.initialScrollPosition
  }

  /// Scrolls to where the document starts again, now that more of it is
  /// shown, if it is still where it started: what it started at may have
  /// moved, or have been too far down to reach. Whether it did.
  ///
  /// https://drafts.csswg.org/css-scroll-snap-2/#post-first-layout-arrivals
  func scrollToStartAgain() -> Bool {
    // The view may round the position it was asked for to the display's pixels.
    guard let started = renderer.startingScrollPosition, abs(scrollPosition - started) < 1,
      let position = startingScrollPosition
    else { return false }
    scroll(to: position)
    renderer.startingScrollPosition = scrollPosition
    return true
  }

  /// Whether going to `url` is a navigation to a fragment of the shown
  /// document: the same address but for the fragment, and with one.
  ///
  /// https://html.spec.whatwg.org/multipage/browsing-the-web.html#navigate-fragid
  func isFragmentNavigation(to url: WebURL) -> Bool {
    guard url.fragment != nil, document != nil, let current = history.current?.url else {
      return false
    }
    return url.serialized(excludingFragment: true) == current.serialized(excludingFragment: true)
  }

  /// Goes to a fragment of the shown document without fetching: saves the
  /// scroll position, pushes an entry for the same document, and scrolls to
  /// the fragment if it indicates anything. A navigation under way goes on.
  func navigateToFragment(_ url: WebURL) {
    guard let shown = history.current else { return }
    history.saveScrollPosition(scrollPosition)
    history.push(url, document: shown.document)
    showCurrentEntryAddress()
    if let position = indicatedScrollPosition() {
      scroll(to: position)
    }
  }

  /// Moves to the entry at `index`, which shows the same document as the
  /// current one: nothing is fetched, the saved position is restored.
  func traverseWithinDocument(to index: Int) {
    cancelNavigation()
    history.saveScrollPosition(scrollPosition)
    let entry = history.entries[index]
    history.move(to: index, url: entry.url, document: entry.document)
    showCurrentEntryAddress()
    scrollShownDocument(restoring: true)
  }

  /// Where the current entry's fragment says to scroll, or nil when it has
  /// none or it indicates nothing.
  private func indicatedScrollPosition() -> Double? {
    guard let fragment = history.current?.url.fragment else { return nil }
    return rendered?.scrollPosition(forFragment: fragment)
  }
}
