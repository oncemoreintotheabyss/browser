/// A font face at a size, as plain data.
///
/// This is enough for a consumer to find the same face the producer shaped
/// with, without the two sharing a font object. It is `Hashable` so a
/// consumer can keep a cache of resolved fonts keyed by it.
///
/// The glyph identifiers in a ``GlyphRun`` only mean something in the exact
/// font file the producer used, so producer and consumer must resolve a
/// ``FontSource`` against the same set of fonts.
///
/// In JSON, `source`, `size`, and `variations` are required;
/// `syntheticBold` and `syntheticOblique` are written only when true.
public struct Font: Sendable, Hashable {
  /// The face.
  public var source: FontSource

  /// The font size in CSS pixels: the height of the em square.
  public var size: Double

  /// For a variable font, the axis values that differ from the face's
  /// defaults, ordered by ``FontVariation/axis`` so that equal fonts compare
  /// equal. Empty for a static font.
  public var variations: [FontVariation]

  /// Whether the glyphs are drawn bolder than the face draws them, because
  /// bold was asked for and the family has no bold face (CSS Fonts 4,
  /// section 3.5: `font-synthesis-weight`). The advances do not change.
  public var syntheticBold: Bool

  /// Whether the glyphs are slanted, because italic or oblique was asked
  /// for and the family has no slanted face (`font-synthesis-style`).
  public var syntheticOblique: Bool

  /// Creates a font. No variations and nothing synthesized unless given.
  public init(
    source: FontSource,
    size: Double,
    variations: [FontVariation] = [],
    syntheticBold: Bool = false,
    syntheticOblique: Bool = false
  ) {
    self.source = source
    self.size = size
    self.variations = variations
    self.syntheticBold = syntheticBold
    self.syntheticOblique = syntheticOblique
  }
}

extension Font: Codable {
  private enum CodingKeys: String, CodingKey {
    case size
    case source
    case syntheticBold
    case syntheticOblique
    case variations
  }

  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    self.init(
      source: try container.decode(FontSource.self, forKey: .source),
      size: try container.decode(Double.self, forKey: .size),
      variations: try container.decode([FontVariation].self, forKey: .variations),
      syntheticBold: try container.decodeIfPresent(Bool.self, forKey: .syntheticBold) ?? false,
      syntheticOblique: try container.decodeIfPresent(Bool.self, forKey: .syntheticOblique)
        ?? false
    )
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(source, forKey: .source)
    try container.encode(size, forKey: .size)
    try container.encode(variations, forKey: .variations)
    if syntheticBold { try container.encode(true, forKey: .syntheticBold) }
    if syntheticOblique { try container.encode(true, forKey: .syntheticOblique) }
  }
}
