/// Turns text into positioned glyphs.
///
/// This is the seam between the parts of the package that decide (where
/// runs start and end, where lines may break) and the part that knows
/// fonts. ``TextShaper`` conforms with CoreText; the fixed-width fake
/// conforms with arithmetic.
protocol RunShaping: Sendable {
  /// Shapes a string that reads in one direction throughout.
  ///
  /// - Parameter features: OpenType feature settings, later ones winning
  ///   over earlier ones for the same tag.
  /// - Returns: Runs in drawing order, left to right. More than one when
  ///   the text needed more than one font. Clusters and ranges are UTF-16
  ///   offsets into `text`.
  func shape(
    _ text: String, font: ResolvedFont, direction: TextDirection, features: [FontFeature]
  ) -> [ShapedRun]

  /// The metrics of a resolved font's first font, or nil when it cannot
  /// be found.
  func metrics(of font: ResolvedFont) -> FontMetrics?
}

extension RunShaping {
  /// Shapes a string with the font's default features.
  func shape(_ text: String, font: ResolvedFont, direction: TextDirection) -> [ShapedRun] {
    shape(text, font: font, direction: direction, features: [])
  }
}
