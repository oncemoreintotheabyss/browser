import DOM

/// The [[CryptographicNonce]] slots of a document's elements, which the engine keeps and the
/// page reads for its Content Security Policy checks: nonce hiding empties an element's
/// `nonce` content attribute, so only the slot still holds the nonce. An engine's bindings
/// conform, and give themselves to the `DocumentHost` they reach the page through as its
/// `cryptographicNonces`.
///
/// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#nonce-attributes
@MainActor
public protocol CryptographicNonces: AnyObject {
  /// `element`'s [[CryptographicNonce]], or nil when no change has reached its slot since the
  /// parser made it, so that its nonce is still its `nonce` content attribute's value. It
  /// reads no tree, so the page may ask while the parser holds it.
  func cryptographicNonce(of element: NodeID) -> String?
}
