/// Decoding an image's bytes, as an `img` element needs to know whether its image loaded and
/// what its natural size is, and a canvas that draws it needs its pixels.
///
/// The page supplies it, so that neither this seam nor a script engine depends on an image
/// decoder, and every image is decoded by one.
///
/// https://html.spec.whatwg.org/multipage/images.html#update-the-image-data
public protocol ImageDecoding {
  /// The natural size of the image `body` holds, in CSS pixels, its type sniffed from the
  /// bytes and `contentType` (the response's `Content-Type`, nil for none) as the MIME
  /// Sniffing standard sniffs images; nil when it is not an image the page decodes.
  ///
  /// https://mimesniff.spec.whatwg.org/#rules-for-sniffing-images-specifically
  func naturalSize(of body: [UInt8], contentType: String?) -> ImageNaturalSize?

  /// The pixels of the image `body` holds, sniffed as ``naturalSize(of:contentType:)`` sniffs
  /// it; nil when it is not an image the page decodes.
  ///
  /// https://html.spec.whatwg.org/multipage/canvas.html#dom-context-2d-drawimage
  func pixels(of body: [UInt8], contentType: String?) -> ImagePixels?
}
