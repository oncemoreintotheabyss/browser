/// One pixel of a ``Bitmap``: 8 bits per channel, sRGB, color premultiplied
/// by alpha.
public struct Pixel: Sendable, Hashable {
  /// The red channel, premultiplied by alpha.
  public var red: UInt8

  /// The green channel, premultiplied by alpha.
  public var green: UInt8

  /// The blue channel, premultiplied by alpha.
  public var blue: UInt8

  /// The alpha channel: 0 is transparent, 255 opaque.
  public var alpha: UInt8

  /// Creates a pixel from its channels. Opaque unless said otherwise.
  public init(red: UInt8, green: UInt8, blue: UInt8, alpha: UInt8 = 255) {
    self.red = red
    self.green = green
    self.blue = blue
    self.alpha = alpha
  }
}
