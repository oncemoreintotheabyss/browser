import DOM

/// Which of a document's inline styles may apply: the engine answers from the document's
/// Content Security Policy (`style-src` with its nonces, hashes, and `'unsafe-inline'`). A
/// `style` element it does not allow is no stylesheet; a `style` attribute it does not allow
/// adds no declarations.
///
/// https://html.spec.whatwg.org/multipage/semantics.html#update-a-style-block
/// https://w3c.github.io/webappsec-csp/#should-block-inline
public protocol InlineStylePolicy: Sendable {
  /// Whether the `style` element's stylesheet, `text`, may apply.
  func allowsStyleElement(_ element: NodeID, text: String, in tree: DOMTree) -> Bool

  /// Whether the element's `style` attribute, `value`, may apply.
  func allowsStyleAttribute(_ element: NodeID, value: String, in tree: DOMTree) -> Bool
}
