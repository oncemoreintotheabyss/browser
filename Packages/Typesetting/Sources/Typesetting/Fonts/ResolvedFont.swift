import DisplayList

/// The installed faces a ``FontRequest`` resolved to.
///
/// Fonts are named the way a display list names them, so the font text is
/// measured and shaped with is, by construction, one a rasterizer can find
/// again.
public struct ResolvedFont: Sendable, Hashable {
  /// The face of the first family in the request that is installed, at the
  /// requested size. CSS calls this the first available font: its metrics
  /// are the ones a line box is built from.
  public var font: Font

  /// The best face of each later family in the request that is installed,
  /// in request order, at the requested size. A character the first font
  /// has no glyph for is looked for in these before the system's own
  /// fallback fonts.
  public var fallbacks: [Font]

  /// The family ``font`` belongs to, as the font names it.
  public var family: String

  /// The weight of ``font`` on the CSS scale, which may differ from the
  /// weight asked for. Nothing is emboldened synthetically.
  public var weight: Double

  /// The width of ``font`` as a CSS percentage, which may differ from the
  /// stretch asked for.
  public var stretch: Double

  /// Whether ``font`` is italic or oblique. False for a request for
  /// `italic` that only an upright face could satisfy: nothing is slanted
  /// synthetically.
  public var isSlanted: Bool

  /// Creates a resolved font.
  public init(
    font: Font,
    fallbacks: [Font] = [],
    family: String,
    weight: Double,
    stretch: Double,
    isSlanted: Bool
  ) {
    self.font = font
    self.fallbacks = fallbacks
    self.family = family
    self.weight = weight
    self.stretch = stretch
    self.isSlanted = isSlanted
  }
}
