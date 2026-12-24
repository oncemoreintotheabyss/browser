import Foundation
import ScriptEngineInterface

/// An `img` element's image as it was fetched, which `Bindings/HTMLImageElement.js` keeps with
/// the element's current request as an opaque object, so a canvas can draw it: decoded again by
/// the page's ``ImageDecoding`` only when it is drawn.
final class NativeLoadedImage: NSObject {
  let body: [UInt8]
  let contentType: String?

  /// Whether the image is CORS-same-origin: its response was not opaque, so drawing it leaves
  /// a canvas origin-clean.
  ///
  /// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#cors-same-origin
  let isOriginClean: Bool

  init(body: [UInt8], contentType: String?, isOriginClean: Bool) {
    self.body = body
    self.contentType = contentType
    self.isOriginClean = isOriginClean
  }
}

/// The native function behind a 2D canvas's `drawImage()`: an image's pixels, from the page's
/// ``ImageDecoding``. `Bindings/HTMLCanvasElement.js` holds the canvas's bitmap and draws.
///
/// https://html.spec.whatwg.org/multipage/canvas.html#dom-context-2d-drawimage
extension DOMBindings {
  func installCanvasFunctions() {
    // `imagePixels(image)`: `image` is a `NativeLoadedImage`. Its width, its height, its
    // unpremultiplied RGBA pixels as a byte string, and "true" when it is origin-clean; an
    // empty array when the page has no decoder or the image does not decode.
    define("imagePixels") { [unowned self] arguments in
      guard let image = arguments.loadedImage(0),
        let pixels = self.host.images?.pixels(of: image.body, contentType: image.contentType)
      else { return .strings([]) }
      return .strings([
        String(pixels.width), String(pixels.height), ByteString.string(of: pixels.rgba),
        String(image.isOriginClean),
      ])
    }
  }
}

extension NativeArguments {
  func loadedImage(_ index: Int) -> NativeLoadedImage? {
    guard index < values.count else { return nil }
    return values[index].toObject() as? NativeLoadedImage
  }
}
