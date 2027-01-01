import DOM

/// The document whose window makes a request, as the request's client sees it: its URL, the
/// referrer policy of its policy container, for a srcdoc document the URL a referrer comes
/// from instead of its own, and the origins of the documents it is framed in.
///
/// https://fetch.spec.whatwg.org/#concept-request-client
/// https://w3c.github.io/webappsec-referrer-policy/#determine-requests-referrer
public struct ResourceClient: Equatable, Sendable {
  /// The document's URL: about:srcdoc for a srcdoc document.
  public var url: String

  /// The referrer policy of the document's policy container, a Referrer Policy token, or the
  /// empty string when it has none.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#policy-container-referrer-policy
  public var referrerPolicy: String

  /// For a srcdoc document, the URL of its nearest ancestor that is not one, which a
  /// request's referrer comes from; nil for any other document.
  public var srcdocAncestorURL: String?

  /// The origins of the documents the document is framed in, its parent's first and the
  /// top-level one's last, which a request's site for cookies comes from; none for a
  /// top-level document, a popup's included.
  ///
  /// https://html.spec.whatwg.org/multipage/nav-history-apis.html#concept-location-ancestor-origins-list
  /// https://html.spec.whatwg.org/multipage/webappapis.html#concept-settings-object-site-for-cookies
  public var ancestorOrigins: [DocumentOrigin]

  public init(
    url: String, referrerPolicy: String = "", srcdocAncestorURL: String? = nil,
    ancestorOrigins: [DocumentOrigin] = []
  ) {
    self.url = url
    self.referrerPolicy = referrerPolicy
    self.srcdocAncestorURL = srcdocAncestorURL
    self.ancestorOrigins = ancestorOrigins
  }
}
