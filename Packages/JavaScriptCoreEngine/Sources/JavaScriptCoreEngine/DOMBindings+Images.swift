import DOM
import Foundation
import ScriptEngineInterface

/// Native functions behind an `img` element's image: `Bindings/HTMLImageElement.js` decides
/// when an image updates and which URL it uses, and the page's ``ResourceFetching`` fetches it
/// as an image.
///
/// https://html.spec.whatwg.org/multipage/images.html#update-the-image-data
extension DOMBindings {
  func installImageFunctions() {
    // `fetchImage(fields, answer)`: `fields` is the URL, mode, credentials mode, and referrer
    // policy. `answer` gets whether the image loaded, its natural width and height, and, when
    // it loaded, the image as a `NativeLoadedImage` for a canvas to draw.
    // False, and no request, when the page has no Fetch.
    define("fetchImage") { [unowned self] arguments in
      guard let fetcher = self.host.fetcher, arguments.values.count > 1 else {
        return .boolean(false)
      }
      let answer = arguments.values[1]
      let request = self.potentialCORSRequest(arguments.strings(0), destination: "image")
      fetcher.fetch(request) { [weak self] response in
        guard let self else { return }
        let size = self.naturalSize(of: response)
        let image: Any =
          size == nil ? NSNull() : response.map(Self.loadedImage(of:)) ?? NSNull()
        self.callFromHost(
          answer, withArguments: [size != nil, size?.width ?? 0, size?.height ?? 0, image])
      }
      return .boolean(true)
    }
  }

  /// The natural size of the image `response` carries, decoded by the page's
  /// ``ImageDecoding``; nil for a network error or an image that does not decode. Without a
  /// decoder, any response loads, with no size.
  ///
  /// https://html.spec.whatwg.org/multipage/images.html#update-the-image-data
  private func naturalSize(of response: ResourceResponse?) -> ImageNaturalSize? {
    guard let response else { return nil }
    guard let images = host.images else { return ImageNaturalSize(width: 0, height: 0) }
    return images.naturalSize(of: response.body, contentType: Self.contentType(of: response))
  }

  private static func loadedImage(of response: ResourceResponse) -> NativeLoadedImage {
    NativeLoadedImage(
      body: response.body, contentType: contentType(of: response),
      isOriginClean: response.type != "opaque")
  }

  /// The response's `Content-Type` values combined, or nil when it has none.
  private static func contentType(of response: ResourceResponse) -> String? {
    let contentTypes = response.headers.filter { $0.name.lowercased() == "content-type" }
    return contentTypes.isEmpty ? nil : contentTypes.map(\.value).joined(separator: ", ")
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
