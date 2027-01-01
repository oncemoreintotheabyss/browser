import DOM

/// The document's Content Security Policy checks of its inline styles, which an engine asks as
/// each is set: "should element's inline behavior be blocked by Content Security Policy?" with
/// type "style" for a `style` element's text, and "style attribute" for a `style` attribute.
///
/// The page owns Content Security Policy and styles the document, so it keeps what it blocked
/// for its cascade. The engine leaves a blocked attribute's declarations out of
/// `element.style`, fires `load` or `error` at a `style` element, and fires the violations a
/// check gives, in a task.
///
/// `isParserInserted` says that the parser set the style. The engine asks about those before
/// the next script runs, by when the parser may have met a `<meta>` policy that came after the
/// style and so does not apply to it.
///
/// A page's child windows ask the same checks over trees of their own, whose elements may have
/// the same IDs.
///
/// https://html.spec.whatwg.org/multipage/semantics.html#update-a-style-block
/// https://drafts.csswg.org/css-style-attr/#interpret
/// https://w3c.github.io/webappsec-csp/#should-block-inline
@MainActor
public protocol InlineStyleChecking: AnyObject {
  /// Whether the `style` element's stylesheet, `text`, is blocked, and the violations to
  /// report: asked when the element is connected, and each time its text changes while it is.
  /// `nonce` is its [[CryptographicNonce]], which nonce hiding may have emptied its `nonce`
  /// attribute of.
  func styleElement(
    _ element: NodeID, text: String, nonce: String, isParserInserted: Bool, in tree: DOMTree
  ) -> InlineBehaviorCheck

  /// Whether `element`'s `style` attribute, set to `value` by markup or by a script's
  /// `setAttribute()`, is blocked, and the violations to report.
  func styleAttribute(
    _ element: NodeID, value: String, isParserInserted: Bool, in tree: DOMTree
  ) -> InlineBehaviorCheck

  /// A script changed `element`'s declarations through `element.style`, or cloned an element
  /// whose attribute applies. No policy checks that, so its `style` attribute, as `tree` has
  /// it, applies whatever an earlier check said.
  func styleAttributeApplies(_ element: NodeID, in tree: DOMTree)
}
