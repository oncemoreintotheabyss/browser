/// The document whose window makes a request, as the request's client sees it: its URL, the
/// referrer policy of its policy container, and, for a srcdoc document, the URL a referrer
/// comes from instead of its own.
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

  public init(url: String, referrerPolicy: String = "", srcdocAncestorURL: String? = nil) {
    self.url = url
    self.referrerPolicy = referrerPolicy
    self.srcdocAncestorURL = srcdocAncestorURL
  }
}
