import ScriptEngineInterface

/// The events of the document's loading, which the page has fired through the bindings, their
/// host's `loadEvents` once installed (`Bindings/DocumentLoadEvents.js`). Each listener is
/// followed by a microtask checkpoint.
///
/// https://html.spec.whatwg.org/multipage/parsing.html#the-end
extension DOMBindings: DocumentLoadEvents {
  func installDocumentReadiness() {
    define("documentReadiness") { [unowned self] _ in .string(self.host.readiness.rawValue) }
  }

  func fireReadyStateChange() { fireAtPage("fireReadyStateChange") }

  func fireDOMContentLoaded() { fireAtPage("fireDOMContentLoaded") }

  func fireLoad() { fireAtPage("fireWindowLoad") }

  /// Calls a binding that fires events, unless the page has no document yet. What the parser
  /// inserted since the last script is brought up to date first, as before a script: the
  /// listeners may reach it, and its iframes' documents load.
  private func fireAtPage(_ binding: String) {
    guard host.document != nil, let fire = shared.forProperty(binding) else { return }
    asEntry { willRunScript() }
    callFromHost(fire, withArguments: [])
  }
}
