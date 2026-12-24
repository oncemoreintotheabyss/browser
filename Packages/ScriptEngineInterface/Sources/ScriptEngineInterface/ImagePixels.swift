/// An image's pixels, as a 2D canvas reads them back once it has drawn the image: `width`
/// by `height` pixels of 8-bit sRGB RGBA, not premultiplied, one row after another from the
/// top with nothing between rows.
///
/// https://html.spec.whatwg.org/multipage/canvas.html#dom-context-2d-getimagedata
public struct ImagePixels: Equatable, Sendable {
  public var width: Int
  public var height: Int

  /// `width` times `height` times 4 bytes: red, green, blue, and alpha for each pixel.
  public var rgba: [UInt8]

  public init(width: Int, height: Int, rgba: [UInt8]) {
    self.width = width
    self.height = height
    self.rgba = rgba
  }
}
