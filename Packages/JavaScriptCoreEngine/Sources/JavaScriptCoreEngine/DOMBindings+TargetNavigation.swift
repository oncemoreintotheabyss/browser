import JavaScriptCore

/// Native functions behind the window a target chooses, for `window.open()`, a hyperlink, and a
/// form's submission, and behind `window.name`.
///
/// https://html.spec.whatwg.org/multipage/document-sequences.html#the-rules-for-choosing-a-navigable
extension DOMBindings {
  func installTargetNavigationFunctions() {
    // `navigateTarget(target, noopener, url, referrerPolicy, contentType, body)`: navigates the
    // window `target` chooses, opened if there is none, to `url`, a parsed URL or the empty
    // string for no navigation, its request from this document with `referrerPolicy`, posting
    // `body` when there is one. Returns its `WindowProxy`; null for a window of its own that
    // `noopener` keeps from this one, and when this window is detached. A page's own window,
    // which cannot be navigated from here, stays.
    define("navigateTarget") { [unowned self] arguments in
      let target = arguments.string(0)
      let noopener = arguments.boolean(1)
      var request = arguments.navigation(from: 2)
      request.client = host.resourceClient
      guard let navigable else { return .object(nil) }
      let window: JSValue?
      if let chosen = navigable.choose(target) {
        if !request.url.isEmpty { chosen.bindings?.navigatesFrame?(request) }
        window = chosen.bindings?.window
      } else {
        let name = target.lowercased() == "_blank" ? "" : target
        window = auxiliaryWindows.open(request, opener: self, name: name, noopener: noopener)
      }
      return .object(noopener && !Navigable.isKeywordForExisting(target) ? nil : window)
    }
    define("targetName") { [unowned self] _ in .string(navigable?.targetName ?? "") }
    define("setTargetName") { [unowned self] arguments in
      navigable?.targetName = arguments.string(0)
      return .nothing
    }
  }
}
