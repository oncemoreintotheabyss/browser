/// The zoom levels a page can have.
public enum PageZoom {
  /// The smallest and largest zoom an engine draws a page at.
  public static let range = 0.25...5.0

  /// `zoom` limited to ``range``.
  public static func limited(_ zoom: Double) -> Double {
    min(max(zoom, range.lowerBound), range.upperBound)
  }
}
