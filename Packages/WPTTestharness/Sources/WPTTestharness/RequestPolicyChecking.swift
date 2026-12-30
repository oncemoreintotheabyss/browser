import DOM
import ScriptEngineInterface

/// A page's Content Security Policy checks of the requests its window makes, which the caller
/// answers over the document's CSP list, as it does the checks of `script` elements
/// (``ScriptPolicyChecking``).
///
/// The run asks before it hands a request to its fetcher: `fetch()`'s, `XMLHttpRequest`'s, an
/// image's, the navigation of an iframe of the page. A `script` element's request is asked of
/// ``ScriptPolicyChecking`` instead, with the element's nonce. The requests a frame's document
/// makes are not asked at all.
///
/// https://fetch.spec.whatwg.org/#main-fetch
@MainActor
public protocol RequestPolicyChecking: AnyObject {
  /// "Report Content Security Policy violations for request" and "should request be blocked by
  /// Content Security Policy?" for `request`, whose client is `document`.
  ///
  /// https://w3c.github.io/webappsec-csp/#report-for-request
  /// https://w3c.github.io/webappsec-csp/#should-block-request
  func request(
    _ request: ResourceRequest, document: NodeID, in tree: DOMTree
  ) -> ScriptPolicyCheck
}
