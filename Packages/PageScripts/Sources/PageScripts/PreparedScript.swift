import DOM
import Infra

/// A parser-inserted `script` element after "prepare the script element": what it runs and
/// when, or nothing when it does not run.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#prepare-the-script-element
enum PreparedScript: Equatable {
  /// Inline: its child text content runs at once.
  case inline(String)

  /// External, without `defer` or `async`: it blocks the parser and runs at once.
  case blocking(source: String)

  /// External with `defer`: it runs in order once the document is parsed.
  case deferred(source: String)

  /// External with `async`: it runs as soon as it can, after the parser has gone on.
  case asynchronous(source: String)

  /// External with an empty `src`: it runs nothing, and fires `error` at the element.
  case emptySource

  /// Prepares an HTML `script` element; nil when it does not run. `source` is the `src`
  /// attribute's value as written, for the caller to resolve.
  init?(_ script: NodeID, in dom: DOMTree) {
    guard dom.namespaceURI(of: script) == .htmlNamespace else { return nil }
    let source = dom.attribute("src", of: script)
    let text = Self.childTextContent(of: script, in: dom)
    // Step 13: no src and no text.
    if source == nil && text.isEmpty { return nil }
    // Step 14: not connected.
    guard dom.isConnected(script) else { return nil }
    // Steps 15 to 17: only classic scripts, and not those marked nomodule.
    guard ScriptType(of: script, in: dom) == .classic else { return nil }
    if dom.hasAttribute("nomodule", of: script) { return nil }
    guard let source else {
      self = .inline(text)
      return
    }
    // Step 31.1: an empty src fires `error` and runs nothing.
    guard !source.isEmpty else {
      self = .emptySource
      return
    }
    self = Self.external(source, script, in: dom)
  }

  /// Step 32: when an external parser-inserted script runs.
  private static func external(_ source: String, _ script: NodeID, in dom: DOMTree) -> Self {
    if dom.hasAttribute("async", of: script) { return .asynchronous(source: source) }
    if dom.hasAttribute("defer", of: script) { return .deferred(source: source) }
    return .blocking(source: source)
  }

  /// The concatenated data of the element's `Text` children, not of its descendants. A CDATA
  /// section, in an XML document, is a `Text` node too.
  ///
  /// https://dom.spec.whatwg.org/#concept-child-text-content
  static func childTextContent(of element: NodeID, in dom: DOMTree) -> String {
    dom.children(of: element)
      .filter { dom.kind(of: $0) == .text || dom.kind(of: $0) == .cdataSection }
      .compactMap { dom.data(of: $0) }
      .joined()
  }
}
