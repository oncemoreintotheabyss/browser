import Fetch
import WebURL

extension Request {
  /// The request an `object` element makes for its `data`: destination
  /// "object", mode "navigate", credentials "include", from the document's
  /// origin, with the document as the referrer.
  ///
  /// https://html.spec.whatwg.org/multipage/iframe-embed-object.html#the-object-element
  /// (the steps that run when the element "needs to be processed")
  static func object(at url: WebURL, for documentURL: WebURL) -> Request {
    var request = Request(url: url)
    request.destination = .object
    request.mode = .navigate
    request.credentialsMode = .include
    request.origin = .origin(documentURL.origin)
    request.referrer = .url(documentURL)
    return request
  }
}
