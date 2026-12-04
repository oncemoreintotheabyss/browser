/// The EXIF Orientation tag (0x0112): how the stored pixels are turned to be
/// shown. The raw values are the tag's; the names are the TIFF 6.0
/// specification's, which give where the stored 0th row and 0th column lie
/// in the image as shown.
public enum EXIFOrientation: Int, Sendable, Hashable, CaseIterable {
  /// Shown as stored.
  case topLeft = 1
  /// Mirrored left to right.
  case topRight = 2
  /// Turned half a turn.
  case bottomRight = 3
  /// Mirrored top to bottom.
  case bottomLeft = 4
  /// Mirrored across the diagonal from top left to bottom right.
  case leftTop = 5
  /// Turned a quarter turn clockwise.
  case rightTop = 6
  /// Mirrored across the diagonal from top right to bottom left.
  case rightBottom = 7
  /// Turned a quarter turn counterclockwise.
  case leftBottom = 8

  /// Whether showing the image exchanges its width and height.
  public var exchangesWidthAndHeight: Bool { rawValue >= 5 }
}
