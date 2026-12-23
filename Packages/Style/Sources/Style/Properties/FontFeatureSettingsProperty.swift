import CSSParser
import StyleOutput

/// `font-feature-settings`: `normal | <feature-tag-value>#`, where
/// `<feature-tag-value>` is `<opentype-tag> [ <integer [0,∞]> | on | off ]?`
/// ([CSS Fonts 4, section 6.12](https://drafts.csswg.org/css-fonts-4/#font-feature-settings-prop)).
/// A tag is a string of four characters from U+20 to U+7E; a value left
/// out is 1. Typesetting does not apply them yet; they are computed for
/// `getComputedStyle()`.
enum FontFeatureSettingsProperty {
  static let definition = PropertyDefinition.longhand(.fontFeatureSettings) { cursor in
    if cursor.consumeKeyword("normal") { return .fontFeatureSettings([]) }
    var settings: [FontFeatureSetting] = []
    repeat {
      guard let setting = setting(&cursor) else { return nil }
      settings.append(setting)
    } while cursor.consumeComma()
    return .fontFeatureSettings(settings)
  }

  private static func setting(_ cursor: inout ValueCursor) -> FontFeatureSetting? {
    guard case .string(let tag) = cursor.next?.tokenKind, isTag(tag) else { return nil }
    _ = cursor.consume()
    if cursor.consumeKeyword("on") { return FontFeatureSetting(tag: tag, value: 1) }
    if cursor.consumeKeyword("off") { return FontFeatureSetting(tag: tag, value: 0) }
    let isLiteral = if case .number = cursor.next?.tokenKind { true } else { false }
    guard let value = cursor.attempt({ $0.consumeInteger() }) else {
      return FontFeatureSetting(tag: tag, value: 1)
    }
    if value >= 0 { return FontFeatureSetting(tag: tag, value: value) }
    return isLiteral ? nil : FontFeatureSetting(tag: tag, value: 0)
  }

  /// `<opentype-tag>`: four characters, each from U+20 to U+7E.
  private static func isTag(_ string: String) -> Bool {
    string.unicodeScalars.count == 4
      && string.unicodeScalars.allSatisfy { (0x20...0x7E).contains($0.value) }
  }
}
