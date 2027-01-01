/// Where the page has the events of its document's loading fired: an engine's bindings
/// conform, and give themselves to the `DocumentHost` they reach the page through as its
/// `loadEvents`.
///
/// Listeners run before each call returns, so the host must hold the tree.
///
/// https://html.spec.whatwg.org/multipage/parsing.html#the-end
@MainActor
public protocol DocumentLoadEvents: AnyObject {
  /// Fires `readystatechange` at the document. The host calls it as its `readiness` changes.
  func fireReadyStateChange()

  /// Fires `DOMContentLoaded` at the document, once it is parsed and its `defer` scripts
  /// have run.
  func fireDOMContentLoaded()

  /// Fires `load` at the window, with the document as its target, then `pageshow`, once
  /// everything the document waits for has loaded.
  func fireLoad()
}
