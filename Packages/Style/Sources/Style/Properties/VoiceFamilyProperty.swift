import CSSParser

/// `voice-family`: `[ <voice-family-name> | <generic-voice> ]# | preserve`,
/// initially implementation-dependent, inherited; the voices to speak an
/// element in, the first available one used:
/// [CSS Speech 1](https://drafts.csswg.org/css-speech-1/#voice-family).
/// Kept as written once it matches. Nothing speaks yet, and `StyleOutput`
/// does not carry it.
enum VoiceFamilyProperty {
  static let property = UncarriedProperty(name: "voice-family", isInherited: true)

  static let definition = PropertyDefinition.uncarriedMatching(property, matches)

  static func matches(_ cursor: inout ValueCursor) -> Bool {
    if cursor.consumeKeyword("preserve") { return true }
    repeat {
      guard SpeechGrammar.attempt(&cursor, matchesGenericVoice) || matchesName(&cursor)
      else { return false }
    } while cursor.consumeComma()
    return true
  }

  /// `<generic-voice> = [ <age>? <gender> <integer>? ]`, with `<age>` one
  /// of `child`, `young`, and `old`, and `<gender>` one of `male`,
  /// `female`, and `neutral`. Followed by a comma or the end, so that
  /// `male voice` is a family name instead.
  private static func matchesGenericVoice(_ cursor: inout ValueCursor) -> Bool {
    _ = SpeechGrammar.matchesKeyword(&cursor, ["child", "old", "young"])
    guard SpeechGrammar.matchesKeyword(&cursor, ["female", "male", "neutral"]) else {
      return false
    }
    _ = cursor.attempt { $0.consumeInteger() }
    return cursor.isAtEnd || cursor.next?.tokenKind == .comma
  }

  /// `<voice-family-name> = <string> | <custom-ident>+`.
  private static func matchesName(_ cursor: inout ValueCursor) -> Bool {
    if case .string = cursor.next?.tokenKind {
      _ = cursor.consume()
      return true
    }
    var count = 0
    while case .identifier(let identifier) = cursor.next?.tokenKind,
      isCustomIdent(identifier)
    {
      _ = cursor.consume()
      count += 1
    }
    return count > 0
  }

  /// A `<custom-ident>`: not a CSS-wide keyword, `default`, or `preserve`.
  private static func isCustomIdent(_ identifier: String) -> Bool {
    let lowercased = identifier.asciiLowercased()
    return lowercased != "default" && lowercased != "preserve"
      && CSSWideKeyword(rawValue: lowercased) == nil
  }
}
