import CSSParser
import StyleOutput

/// `text-justify`: `auto | none | inter-word | inter-character`, and the legacy `distribute`,
/// an alias of `inter-character`
/// ([CSS Text 3, section 6.4](https://drafts.csswg.org/css-text-3/#text-justify-property)).
enum TextJustifyProperty {
  static let definition = PropertyDefinition.longhand(.textJustify) { cursor in
    if cursor.consumeKeyword("distribute") {
      return .keyword(TextJustify.interCharacter.rawValue)
    }
    return ValueGrammar.keyword(&cursor, ValueGrammar.keywords(of: TextJustify.self))
  }
}
