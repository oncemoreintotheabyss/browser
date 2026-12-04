import DisplayList
import Raster

/// Draws commands with the CoreGraphics rasterizer onto a surface of whole
/// CSS pixels.
func render(
  _ commands: [Command],
  width: Double,
  height: Double,
  scale: Double = 1,
  resources: RasterResources = RasterResources()
) throws -> Bitmap {
  try CoreGraphicsRasterizer().render(
    DisplayList(commands: commands),
    size: Size(width: width, height: height),
    scale: scale,
    resources: resources
  )
}

extension Pixel {
  static let black = Self(red: 0, green: 0, blue: 0)
  static let blue = Self(red: 0, green: 0, blue: 255)
  static let clear = Self(red: 0, green: 0, blue: 0, alpha: 0)
  static let green = Self(red: 0, green: 255, blue: 0)
  static let red = Self(red: 255, green: 0, blue: 0)
  static let white = Self(red: 255, green: 255, blue: 255)
}

extension Color {
  static let blue = Self(red: 0, green: 0, blue: 1)
  static let green = Self(red: 0, green: 1, blue: 0)
  static let red = Self(red: 1, green: 0, blue: 0)
}

extension Command {
  /// A fill of the rectangle with these edges.
  static func fill(left: Double, top: Double, width: Double, height: Double, color: Color) -> Self {
    .fillRectangle(
      rectangle: Rectangle(left: left, top: top, width: width, height: height),
      color: color
    )
  }
}

extension Bitmap {
  /// How many pixels are exactly this one.
  func count(of pixel: Pixel) -> Int {
    var count = 0
    for row in 0..<height {
      for column in 0..<width where self.pixel(column: column, row: row) == pixel {
        count += 1
      }
    }
    return count
  }

  /// Whether every pixel in a block is exactly this one.
  func isFilled(with pixel: Pixel, columns: Range<Int>, rows: Range<Int>) -> Bool {
    rows.allSatisfy { row in
      columns.allSatisfy { column in self.pixel(column: column, row: row) == pixel }
    }
  }
}
