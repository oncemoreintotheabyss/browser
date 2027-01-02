import DOM
import ScriptEngineInterface

/// One document's Content Security Policies, as a page's run asks about them: the page's own,
/// which the caller gives the run, and each of its frames' and popups', which the run gets
/// from the policies of the document they are made in. The caller backs it with WebSecurity's
/// `CSPList`: this package cannot depend on WebSecurity, whose tests depend on this package.
///
/// Each document has one of its own, because a `NodeID` names a different node in each
/// document's tree: a check is only asked about the elements of the document it belongs to,
/// and of the about:blank documents made in it, whose policies are a clone of its.
///
/// https://html.spec.whatwg.org/multipage/browsers.html#policy-containers
@MainActor
public protocol DocumentPolicies: AnyObject {
  /// Checks the document's `script` elements; nil to run every one.
  var scriptPolicy: (any ScriptPolicyChecking)? { get }

  /// Checks the document's other requests and its iframes' navigations; nil to make every one.
  var requestPolicy: (any RequestPolicyChecking)? { get }

  /// Whether a policy's `sandbox` directive gives the document an opaque origin: one without
  /// `allow-same-origin`.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#csp-derived-sandboxing-flags
  var sandboxesOrigin: Bool { get }

  /// Whether the document may load in a frame, by the response that delivered these policies:
  /// its `frame-ancestors` directives and its `X-Frame-Options`. Always, for policies the
  /// document inherited. `url` is the response's, `origin` the one the document would have,
  /// and `ancestorOrigins` those of the documents the frame is in, its parent's first; empty
  /// for a popup.
  ///
  /// https://html.spec.whatwg.org/multipage/document-lifecycle.html#the-x-frame-options-header
  /// https://w3c.github.io/webappsec-csp/#frame-ancestors-navigation-response
  func allowsFraming(
    at url: String, origin: DocumentOrigin, ancestorOrigins: [DocumentOrigin]
  ) -> Bool

  /// Gives the document's host the services that answer for its policies: `trustedTypes`,
  /// `policyDelivery`, `eventHandlerAttributes`, `inlineStyles`, `webSockets`, and
  /// `baseURLs`. One it leaves alone is the page's. The run replaces the host's fetcher,
  /// frames, and scripts itself, over ``scriptPolicy`` and ``requestPolicy``.
  func setServices(of host: DocumentHost)

  /// The policies of a document made from a response with `headers`.
  func delivered(by headers: [HeaderEntry]) -> any DocumentPolicies

  /// A clone of this document's policies as they are now, which a document made in it has when
  /// it has no response of its own: a srcdoc one, or one from a `blob:`, `data:`, or `about:`
  /// URL. The policies `document`'s `<meta>` elements delivered so far are among them.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#determining-navigation-params-policy-container
  func inherited(from document: NodeID, in tree: DOMTree) -> any DocumentPolicies
}
