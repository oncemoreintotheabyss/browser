import Fetch
import WebURL

extension Request {
  /// The request a document makes for a stylesheet it links to or
  /// imports: destination "style", mode "no-cors", credentials "include",
  /// from the document's origin, with the document as the referrer. The
  /// referrer policy is left empty, so Fetch applies the policy
  /// container's, which is the default policy
  /// (`strict-origin-when-cross-origin`).
  ///
  /// https://html.spec.whatwg.org/multipage/semantics.html#fetching-and-processing-a-resource-from-a-link-element
  static func stylesheet(at url: WebURL, for documentURL: WebURL) -> Request {
    var request = Request(url: url)
    request.destination = .style
    request.mode = .noCORS
    request.credentialsMode = .include
    request.origin = .origin(documentURL.origin)
    request.referrer = .url(documentURL)
    return request
  }
}
