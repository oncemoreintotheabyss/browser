import DOM
import ScriptEngineInterface

/// Native functions behind a `video` or `audio` element's media: `Bindings/HTMLMediaElement.js`
/// decides when a media element loads and from which URL, and the page's ``ResourceFetching``
/// fetches it.
///
/// https://html.spec.whatwg.org/multipage/media.html#concept-media-load-resource
extension DOMBindings {
  func installMediaFunctions() {
    // `fetchMedia(fields, destination, answer)`: `fields` is the URL, mode, credentials mode,
    // and referrer policy; `destination` is "video" or "audio". `answer` is called once the
    // fetch is answered. False, and no request, when the page has no Fetch.
    define("fetchMedia") { [unowned self] arguments in
      guard let fetcher = self.host.fetcher, arguments.values.count > 2 else {
        return .boolean(false)
      }
      let answer = arguments.values[2]
      let request = self.potentialCORSRequest(
        arguments.strings(0), destination: arguments.string(1))
      fetcher.fetch(request) { [weak self] _ in
        self?.callFromHost(answer, withArguments: [])
      }
      return .boolean(true)
    }
  }

  /// Tells the media bindings that an attribute of `element` was set, changed, or removed,
  /// when `element` is a `video` or an `audio`.
  func mediaAttributeChanged(_ name: String, of element: NodeID) {
    let dom = host.tree.dom
    guard dom.namespaceURI(of: element) == .htmlNamespace,
      let localName = dom.localName(of: element),
      ["audio", "video"].contains(localName)
    else { return }
    shared.invokeMethod("mediaAttributeChanged", withArguments: [handle(for: element), name])
  }
}
