import DOM

/// How a document's Content Security Policies were delivered, which an engine's bindings ask
/// for HTML's nonce hiding: an element's `nonce` content attribute is emptied when the element
/// is inserted into a document whose CSP list contains a header-delivered policy.
///
/// The page owns Content Security Policy (its parser and the document's CSP list); the engine
/// owns the `nonce` attribute's insertion steps and the element's [[CryptographicNonce]]. The
/// engine asks each time an element with a nonce is inserted.
///
/// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#nonce-attributes
@MainActor
public protocol ContentSecurityPolicyDelivery: AnyObject {
  /// Whether `document`'s CSP list contains a policy whose source is "header": one its
  /// response's `Content-Security-Policy` or `Content-Security-Policy-Report-Only` header
  /// delivered, rather than a `<meta>` element.
  ///
  /// https://w3c.github.io/webappsec-csp/#contains-a-header-delivered-content-security-policy
  func hasHeaderDeliveredPolicy(document: NodeID, in tree: DOMTree) -> Bool
}
