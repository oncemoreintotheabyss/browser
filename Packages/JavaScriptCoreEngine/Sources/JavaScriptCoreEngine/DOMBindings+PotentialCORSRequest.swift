import ScriptEngineInterface

extension DOMBindings {
  /// The request for an element's resource, an image's or a media element's: `fields` are its
  /// URL, its mode (no-cors or cors, as its `crossorigin` says), its credentials mode, and its
  /// referrer policy, sent from the origin of the realm's document.
  ///
  /// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#create-a-potential-cors-request
  func potentialCORSRequest(_ fields: [String], destination: String) -> ResourceRequest {
    let field = { (index: Int) in index < fields.count ? fields[index] : "" }
    return ResourceRequest(
      url: field(0), mode: field(1), credentials: field(2), referrerPolicy: field(3),
      origin: host.document.map { host.tree.dom.origin(of: $0) }, destination: destination,
      client: host.resourceClient)
  }
}
