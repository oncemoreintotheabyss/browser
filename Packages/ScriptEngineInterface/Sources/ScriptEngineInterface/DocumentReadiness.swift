/// How far a document has loaded, as `document.readyState` gives it.
///
/// https://html.spec.whatwg.org/multipage/dom.html#current-document-readiness
public enum DocumentReadiness: String, Sendable {
  /// It is being parsed.
  case loading

  /// It is parsed, and its `defer` scripts or what it loads are still to come.
  case interactive

  /// It and everything it waits for have loaded. A document nothing parses starts here.
  case complete
}
