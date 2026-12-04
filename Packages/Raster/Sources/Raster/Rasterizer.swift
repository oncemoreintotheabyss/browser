import DisplayList

/// Something that turns a display list into pixels.
///
/// This is the boundary between callers and drawing backends. Callers hold
/// `any Rasterizer` and never name a backend's types, so a backend can be
/// swapped without changing them. ``CoreGraphicsRasterizer`` is the first.
public protocol Rasterizer: Sendable {
  /// Draws a display list onto a new, transparent surface.
  ///
  /// - Parameters:
  ///   - displayList: The commands to draw.
  ///   - size: The size of the surface in CSS pixels.
  ///   - scale: How many pixels make one CSS pixel along each axis. The
  ///     bitmap is `size * scale` pixels, rounded up to whole pixels.
  ///   - resources: The images and fonts the list names by identifier.
  /// - Throws: ``RasterError/invalidSurface(width:height:)`` when the
  ///   surface has no pixels or cannot be allocated.
  func render(
    _ displayList: DisplayList,
    size: Size,
    scale: Double,
    resources: RasterResources
  ) throws -> Bitmap
}

extension Rasterizer {
  /// Draws a display list that names no images and no loaded fonts, at one
  /// pixel per CSS pixel unless given a scale.
  public func render(_ displayList: DisplayList, size: Size, scale: Double = 1) throws -> Bitmap {
    try render(displayList, size: size, scale: scale, resources: RasterResources())
  }
}
