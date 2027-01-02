/// The native function behind `window.close()`. `DOMBindings+TargetNavigation.swift` has
/// `window.open()`'s.
///
/// https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-window-close
extension DOMBindings {
  func installAuxiliaryWindowFunctions() {
    // `closeWindow()`: closes this window when it is an auxiliary one; false otherwise.
    define("closeWindow") { [unowned self] _ in
      guard let closesWindow else { return .boolean(false) }
      closesWindow()
      return .boolean(true)
    }
  }
}
