import CoreGraphics
import DisplayList

/// A ``Rasterizer`` that draws on the CPU with CoreGraphics and CoreText.
public struct CoreGraphicsRasterizer: Rasterizer {
  /// The most pixels a surface may have along one axis.
  static let maximumDimension = 16_384.0

  /// Creates a rasterizer. It holds no state; one can be shared freely.
  public init() {}

  public func render(
    _ displayList: DisplayList,
    size: Size,
    scale: Double,
    resources: RasterResources
  ) throws -> Bitmap {
    let pixelWidth = (size.width * scale).rounded(.up)
    let pixelHeight = (size.height * scale).rounded(.up)
    let valid = 1...Self.maximumDimension
    guard valid.contains(pixelWidth), valid.contains(pixelHeight) else {
      throw RasterError.invalidSurface(width: pixelWidth, height: pixelHeight)
    }
    let width = Int(pixelWidth)
    let height = Int(pixelHeight)
    guard let context = Self.makeContext(width: width, height: height) else {
      throw RasterError.invalidSurface(width: pixelWidth, height: pixelHeight)
    }

    // CoreGraphics puts the origin at the bottom-left with `y` growing
    // upward. Turn it into the display list's: top-left, `y` downward, in
    // CSS pixels.
    context.translateBy(x: 0, y: Double(height))
    context.scaleBy(x: scale, y: -scale)
    Painter(context: context, resources: resources).draw(displayList)

    return Bitmap(width: width, height: height, scale: scale, bytes: Self.bytes(of: context))
  }

  /// A transparent sRGB context with 8 bits per channel, premultiplied
  /// alpha, bytes in the order red, green, blue, alpha, and no row padding.
  private static func makeContext(width: Int, height: Int) -> CGContext? {
    guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
    let context = CGContext(
      data: nil,
      width: width,
      height: height,
      bitsPerComponent: 8,
      bytesPerRow: width * Bitmap.bytesPerPixel,
      space: colorSpace,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )
    // Text is antialiased in gray, never with colored subpixels: LCD
    // smoothing depends on the display and is wrong on a transparent
    // surface. Glyphs keep their fractional positions.
    context?.setShouldSmoothFonts(false)
    context?.setShouldSubpixelPositionFonts(true)
    context?.setShouldSubpixelQuantizeFonts(false)
    return context
  }

  private static func bytes(of context: CGContext) -> [UInt8] {
    let count = context.height * context.bytesPerRow
    guard let data = context.data else { return [UInt8](repeating: 0, count: count) }

    let buffer = UnsafeRawBufferPointer(start: data, count: count)
    return [UInt8](buffer)
  }
}
