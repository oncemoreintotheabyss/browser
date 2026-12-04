import CoreText
import Foundation

/// Shapes text with CoreText: characters in, positioned glyphs out.
///
/// CoreText chooses glyphs, applies the font's ligatures, kerning, and mark
/// positioning, and falls back to another font for a character the first
/// font has no glyph for. Nothing here shapes; this type only asks, and
/// turns the answer into plain data.
public struct TextShaper: Sendable, RunShaping {
  /// Creates a shaper. It holds nothing; fonts are remembered process-wide.
  public init() {}

  /// Shapes a string that reads in one direction throughout.
  ///
  /// The direction is forced, as a bidirectional override: the caller has
  /// already split the text into runs of one direction, and a run of
  /// digits inside right-to-left text is its own left-to-right run.
  ///
  /// - Parameters:
  ///   - text: The text. Offsets in the result are UTF-16 offsets into it.
  ///   - font: The font to shape with, and the fonts to try, in order,
  ///     for characters it has no glyph for. After those, CoreText falls
  ///     back to the system's fonts.
  ///   - direction: The direction the text reads in.
  /// - Returns: Runs in drawing order, left to right, each positioned from
  ///   its own origin: the second run's origin is the first run's
  ///   ``ShapedRun/advance`` to the right of the first's. There is more
  ///   than one run when the text needed more than one font. Empty when
  ///   the text is empty or the font cannot be found.
  public func shape(_ text: String, font: ResolvedFont, direction: TextDirection) -> [ShapedRun] {
    shape(text, font: font, direction: direction, features: [])
  }

  /// Shapes a string that reads in one direction throughout, with OpenType
  /// feature settings (CSS `font-feature-settings`).
  ///
  /// The settings go on the first font, as `kCTFontFeatureSettingsAttribute`
  /// in its simplified form, a tag and a value; a later setting of a tag
  /// wins over an earlier one. Fallback fonts take their defaults.
  ///
  /// - Parameters:
  ///   - text: The text. Offsets in the result are UTF-16 offsets into it.
  ///   - font: The font to shape with, and its fallbacks.
  ///   - direction: The direction the text reads in.
  ///   - features: The feature settings.
  /// - Returns: As ``shape(_:font:direction:)``.
  public func shape(
    _ text: String, font: ResolvedFont, direction: TextDirection, features: [FontFeature]
  ) -> [ShapedRun] {
    guard !text.isEmpty, let cachedFont = CoreTextFontCache.font(for: font) else { return [] }
    let coreTextFont = features.isEmpty ? cachedFont : Self.font(cachedFont, with: features)

    let attributes: [CFString: Any] = [
      kCTFontAttributeName: coreTextFont,
      kCTWritingDirectionAttributeName: [NSNumber(value: Self.override(for: direction))],
    ]
    let attributed = CFAttributedStringCreate(nil, text as CFString, attributes as CFDictionary)
    guard let attributed else { return [] }

    let line = CTLineCreateWithAttributedString(attributed)
    return CoreTextRunReader(resolved: font).runs(of: line)
  }

  /// The metrics of a resolved font's first font at its size, or nil when
  /// it cannot be found.
  public func metrics(of font: ResolvedFont) -> FontMetrics? {
    CoreTextFontCache.font(for: font).map { FontMetrics(coreTextFont: $0) }
  }

  private static func font(_ font: CTFont, with features: [FontFeature]) -> CTFont {
    let settings = features.map { [$0.tag as CFString, NSNumber(value: $0.value)] as CFArray }
    let attributes = [kCTFontFeatureSettingsAttribute: settings] as CFDictionary
    let descriptor = CTFontDescriptorCreateWithAttributes(attributes)
    return CTFontCreateCopyWithAttributes(font, 0, nil, descriptor)
  }

  /// The `kCTWritingDirectionAttributeName` value that forces a direction.
  private static func override(for direction: TextDirection) -> Int {
    let base: CTWritingDirection = direction == .rightToLeft ? .rightToLeft : .leftToRight
    return Int(base.rawValue) | kCTWritingDirectionOverride
  }
}
