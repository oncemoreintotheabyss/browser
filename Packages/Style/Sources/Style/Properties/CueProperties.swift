/// `cue-before`, `cue-after`, and their shorthand `cue`, the sounds played
/// around an element's speech:
/// [CSS Speech 1](https://drafts.csswg.org/css-speech-1/#cue-props).
/// Each longhand is `<url> <decibel>? | none`, initially `none`, not
/// inherited, kept as written once it matches. Nothing speaks yet, and
/// `StyleOutput` does not carry them.
enum CueProperties {
  static let beforeProperty = UncarriedProperty(name: "cue-before", isInherited: false)
  static let afterProperty = UncarriedProperty(name: "cue-after", isInherited: false)

  static let cueBefore = PropertyDefinition.uncarriedMatching(beforeProperty, matches)
  static let cueAfter = PropertyDefinition.uncarriedMatching(afterProperty, matches)

  /// `<'cue-before'> <'cue-after'>?`: "If only one value is given, it
  /// applies to both properties."
  static let cue = PropertyDefinition.pair(
    .uncarried(beforeProperty), .uncarried(afterProperty), UncarriedGrammar.matched(matches))

  static func matches(_ cursor: inout ValueCursor) -> Bool {
    if cursor.consumeKeyword("none") { return true }
    guard SpeechGrammar.matchesURL(&cursor) else { return false }
    _ = SpeechGrammar.matchesDecibel(&cursor)
    return true
  }
}
