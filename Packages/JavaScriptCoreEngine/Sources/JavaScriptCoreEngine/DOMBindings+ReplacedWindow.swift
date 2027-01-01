/// What a window takes over from the initial about:blank one it replaced.
extension DOMBindings {
  /// Takes over the listeners, handlers, and properties scripts put on the initial about:blank
  /// window this one replaced, once this one has its document and if the two documents have
  /// the same origin. The host puts the document in only after it has the window, so every
  /// call from the host looks first.
  ///
  /// https://html.spec.whatwg.org/multipage/document-lifecycle.html#initialise-the-document-object
  func takeOverReplacedWindow() {
    guard let replaced = replacedInitialWindow, let document = host.document else { return }
    replacedInitialWindow = nil
    guard let initial = replaced.host.document,
      replaced.host.tree.dom.origin(of: initial) == host.tree.dom.origin(of: document)
    else { return }
    shared.invokeMethod("takeOverWindow", withArguments: [replaced.shared])
  }
}
