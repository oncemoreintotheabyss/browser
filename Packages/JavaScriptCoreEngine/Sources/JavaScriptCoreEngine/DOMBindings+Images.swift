import DOM
import ScriptEngineInterface

/// Native functions behind an `img` element's image: `Bindings/HTMLImageElement.js` decides
/// when an image updates and which URL it uses, and the page's ``ResourceFetching`` fetches it
/// as an image.
///
/// https://html.spec.whatwg.org/multipage/images.html#update-the-image-data
extension DOMBindings {
  func installImageFunctions() {
    // `fetchImage(fields, answer)`: `fields` is the URL, mode, credentials mode, and referrer
    // policy. `answer` gets whether the image loaded: true for any answer but a network
    // error. False, and no request, when the page has no Fetch.
    define("fetchImage") { [unowned self] arguments in
      guard let fetcher = self.host.fetcher, arguments.values.count > 1 else {
        return .boolean(false)
      }
      let answer = arguments.values[1]
      fetcher.fetch(self.imageRequest(arguments.strings(0))) { [weak self] response in
        self?.callFromHost(answer, withArguments: [response != nil])
      }
      return .boolean(true)
    }
  }

  /// The request for an image: no-cors or cors as its `crossorigin` says, from the origin of
  /// the realm's document.
  ///
  /// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#create-a-potential-cors-request
  private func imageRequest(_ fields: [String]) -> ResourceRequest {
    let field = { (index: Int) in index < fields.count ? fields[index] : "" }
    return ResourceRequest(
      url: field(0), mode: field(1), credentials: field(2), referrerPolicy: field(3),
      origin: host.document.map { host.tree.dom.origin(of: $0) }, destination: "image",
      client: host.resourceClient)
  }

  /// Tells the image bindings that an attribute of `element` was set, changed, or removed,
  /// when `element` is an `img`, a `source`, or an `input`, the elements whose attributes can
  /// change an image.
  func imageAttributeChanged(_ name: String, of element: NodeID) {
    let dom = host.tree.dom
    guard dom.namespaceURI(of: element) == .htmlNamespace,
      let localName = dom.localName(of: element),
      ["img", "input", "source"].contains(localName)
    else { return }
    shared.invokeMethod("imageAttributeChanged", withArguments: [handle(for: element), name])
  }
}
