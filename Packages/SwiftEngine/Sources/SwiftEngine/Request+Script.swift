import Fetch
import WebURL

extension Request {
  /// The request a parser-inserted `script` element without a `crossorigin` attribute makes
  /// for its classic script: destination "script", mode "no-cors", credentials "include", from
  /// the document's origin, with the document as the referrer.
  ///
  /// https://html.spec.whatwg.org/multipage/webappapis.html#fetch-a-classic-script
  static func script(at url: WebURL, for documentURL: WebURL) -> Request {
    var request = Request(url: url)
    request.destination = .script
    request.mode = .noCORS
    request.credentialsMode = .include
    request.origin = .origin(documentURL.origin)
    request.referrer = .url(documentURL)
    return request
  }
}
