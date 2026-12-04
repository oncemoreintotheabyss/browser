/// A font face at a size, as plain data.
///
/// This is enough for a consumer to find the same face the producer shaped
/// with, without the two sharing a font object. It is `Hashable` so a
/// consumer can keep a cache of resolved fonts keyed by it.
///
/// The glyph identifiers in a ``GlyphRun`` only mean something in the exact
/// font file the producer used, so producer and consumer must resolve a
/// ``FontSource`` against the same set of fonts.
public struct Font: Sendable, Hashable, Codable {
  /// The face.
  public var source: FontSource

  /// The font size in CSS pixels: the height of the em square.
  public var size: Double

  /// For a variable font, the axis values that differ from the face's
  /// defaults, ordered by ``FontVariation/axis`` so that equal fonts compare
  /// equal. Empty for a static font.
  public var variations: [FontVariation]

  /// Creates a font. No variations unless given.
  public init(source: FontSource, size: Double, variations: [FontVariation] = []) {
    self.source = source
    self.size = size
    self.variations = variations
  }
}
