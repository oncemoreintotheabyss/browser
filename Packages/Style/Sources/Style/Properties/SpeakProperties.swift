/// `speak` and `speak-as`, whether and how an element's text is spoken:
/// [CSS Speech 1](https://drafts.csswg.org/css-speech-1/#speaking-props).
/// Both inherit. Nothing speaks yet, and `StyleOutput` does not carry them.
enum SpeakProperties {
  static let speakProperty = UncarriedProperty(name: "speak", isInherited: true)
  static let speakAsProperty = UncarriedProperty(name: "speak-as", isInherited: true)

  /// `auto | never | always`, initially `auto`.
  static let speak = PropertyDefinition.uncarried(speakProperty) { cursor in
    ValueGrammar.keyword(&cursor, ["always", "auto", "never"])
  }

  /// `normal | spell-out || digits || [ literal-punctuation | no-punctuation ]`,
  /// initially `normal`: the keywords in the grammar's order.
  static let speakAs = PropertyDefinition.uncarried(speakAsProperty) { cursor in
    if cursor.consumeKeyword("normal") { return .keyword("normal") }
    var spellOut = false
    var digits = false
    var punctuation: String?
    while let keyword = cursor.nextKeyword {
      switch keyword {
      case "spell-out" where !spellOut: spellOut = true
      case "digits" where !digits: digits = true
      case "literal-punctuation" where punctuation == nil,
        "no-punctuation" where punctuation == nil:
        punctuation = keyword
      default: return nil
      }
      _ = cursor.consume()
    }
    let keywords = [spellOut ? "spell-out" : nil, digits ? "digits" : nil, punctuation]
      .compactMap(\.self)
    return keywords.isEmpty ? nil : .keywords(keywords)
  }
}
