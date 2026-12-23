import DOM

/// A `script` element a script inserted, after "prepare the script element": what it runs,
/// or nothing when it does not run. Unlike the parser's, an inserted external script never
/// blocks anything, so `defer` and `async` make no difference to what the page does with it.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#prepare-the-script-element
public enum InsertedScript: Equatable, Sendable {
  /// Inline: its child text content runs at once.
  case inline(String)

  /// External: the page fetches `source`, the `src` attribute's value as written, runs it, and
  /// fires `load` or `error`.
  case external(source: String)

  /// External with an empty `src`: it runs nothing, and fires `error` at the element.
  case emptySource

  /// Prepares an HTML `script` element; nil when it does not run.
  public init?(_ script: NodeID, in dom: DOMTree) {
    switch PreparedScript(script, in: dom) {
    case nil: return nil
    case .inline(let text): self = .inline(text)
    case .emptySource: self = .emptySource
    case .asynchronous(let source), .blocking(let source), .deferred(let source):
      self = .external(source: source)
    }
  }
}
