/// Native functions behind `window.open()` and `window.close()`.
///
/// https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-open
extension DOMBindings {
  func installAuxiliaryWindowFunctions() {
    // `openWindow(noopener, url, referrerPolicy)`: opens an auxiliary window navigated to
    // `url`, a parsed URL or about:blank, with no opener when `noopener` is true and its
    // request with `referrerPolicy`, and returns its `WindowProxy`; null when the window has
    // no document.
    define("openWindow") { [unowned self] arguments in
      .object(
        auxiliaryWindows.open(
          arguments.navigation(from: 1), opener: self, noopener: arguments.boolean(0)))
    }
    // `closeWindow()`: closes this window when it is an auxiliary one; false otherwise.
    define("closeWindow") { [unowned self] _ in
      guard let closesWindow else { return .boolean(false) }
      closesWindow()
      return .boolean(true)
    }
  }
}
