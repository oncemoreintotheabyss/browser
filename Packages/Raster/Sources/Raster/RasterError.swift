/// Why rasterizing or encoding failed.
public enum RasterError: Error, Sendable, Hashable {
  /// The image could not be encoded.
  case encodingFailed

  /// The surface has no pixels, or more than the backend can allocate: its
  /// size in pixels after applying the scale factor.
  case invalidSurface(width: Double, height: Double)
}
