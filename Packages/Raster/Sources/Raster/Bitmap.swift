/// The pixels a ``Rasterizer`` produced, as plain data.
///
/// Rows run top to bottom and pixels left to right, four bytes each in the
/// order red, green, blue, alpha, with no padding between rows. Colors are
/// sRGB, premultiplied by alpha.
public struct Bitmap: Sendable, Hashable {
  /// The number of bytes one pixel takes.
  public static let bytesPerPixel = 4

  /// The number of pixels in a row.
  public let width: Int

  /// The number of rows.
  public let height: Int

  /// How many pixels make one CSS pixel along each axis.
  public let scale: Double

  /// The pixel data: `width * height * 4` bytes.
  public let bytes: [UInt8]

  /// Creates a bitmap from its pixel data.
  ///
  /// - Precondition: `bytes.count == width * height * 4`.
  public init(width: Int, height: Int, scale: Double, bytes: [UInt8]) {
    precondition(bytes.count == width * height * Self.bytesPerPixel, "wrong number of bytes")
    self.width = width
    self.height = height
    self.scale = scale
    self.bytes = bytes
  }

  /// The pixel in a column (counted from the left) of a row (counted from
  /// the top).
  ///
  /// - Precondition: the column and row are inside the bitmap.
  public func pixel(column: Int, row: Int) -> Pixel {
    precondition((0..<width).contains(column) && (0..<height).contains(row), "outside the bitmap")
    let offset = (row * width + column) * Self.bytesPerPixel
    return Pixel(
      red: bytes[offset],
      green: bytes[offset + 1],
      blue: bytes[offset + 2],
      alpha: bytes[offset + 3]
    )
  }
}
