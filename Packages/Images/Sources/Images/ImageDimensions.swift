/// A width and a height, in whole pixels: image pixels or CSS pixels, as each
/// property that holds one says.
public struct ImageDimensions: Sendable, Hashable, CustomStringConvertible {
  public var width: Int
  public var height: Int

  public init(width: Int, height: Int) {
    self.width = width
    self.height = height
  }

  /// Width and height exchanged, as a quarter turn leaves them.
  public var transposed: ImageDimensions { ImageDimensions(width: height, height: width) }

  public var description: String { "\(width)x\(height)" }
}
