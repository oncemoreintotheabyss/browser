import Fetch
import WebURL

extension Request {
  /// The request an `img` element without a `crossorigin` attribute makes
  /// for its image: destination "image", mode "no-cors", credentials
  /// "include", from the document's origin, with the document as the
  /// referrer.
  ///
  /// https://html.spec.whatwg.org/multipage/images.html#update-the-image-data
  /// (step 23's "create a potential-CORS request" with the attribute's
  /// state "No CORS")
  static func image(at url: WebURL, for documentURL: WebURL) -> Request {
    var request = Request(url: url)
    request.destination = .image
    request.mode = .noCORS
    request.credentialsMode = .include
    request.origin = .origin(documentURL.origin)
    request.referrer = .url(documentURL)
    return request
  }
}
