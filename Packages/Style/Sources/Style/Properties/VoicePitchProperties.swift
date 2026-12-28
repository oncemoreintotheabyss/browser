/// `voice-pitch` and `voice-range`, the average pitch of an element's
/// voice and how much it varies:
/// [CSS Speech 1](https://drafts.csswg.org/css-speech-1/#voice-props-voice-pitch).
/// Both are `<frequency [0Hz,∞]> && absolute | [ <pitch> || <relative> ]`,
/// with `<pitch>` one of `x-low`, `low`, `medium`, `high`, and `x-high`,
/// and `<relative>` `<frequency [0Hz,∞]> | <semitones> | <percentage>`;
/// initially `medium`, inherited, and kept as written once they match.
/// Nothing speaks yet, and `StyleOutput` does not carry them.
enum VoicePitchProperties {
  static let pitchProperty = UncarriedProperty(name: "voice-pitch", isInherited: true)
  static let rangeProperty = UncarriedProperty(name: "voice-range", isInherited: true)

  static let voicePitch = PropertyDefinition.uncarriedMatching(pitchProperty, matches)
  static let voiceRange = PropertyDefinition.uncarriedMatching(rangeProperty, matches)

  static func matches(_ cursor: inout ValueCursor) -> Bool {
    if cursor.consumeKeyword("absolute") { return SpeechGrammar.matchesFrequency(&cursor) }
    if SpeechGrammar.matchesFrequency(&cursor) {
      if !cursor.consumeKeyword("absolute") { _ = matchesPitch(&cursor) }
      return true
    }
    return SpeechGrammar.matchesEither(&cursor, matchesPitch, matchesRelative)
  }

  /// `x-low | low | medium | high | x-high`.
  private static func matchesPitch(_ cursor: inout ValueCursor) -> Bool {
    SpeechGrammar.matchesKeyword(&cursor, ["high", "low", "medium", "x-high", "x-low"])
  }

  /// `<frequency [0Hz,∞]> | <semitones> | <percentage>`.
  private static func matchesRelative(_ cursor: inout ValueCursor) -> Bool {
    SpeechGrammar.matchesFrequency(&cursor) || SpeechGrammar.matchesSemitones(&cursor)
      || cursor.consumePercentage() != nil
  }
}
