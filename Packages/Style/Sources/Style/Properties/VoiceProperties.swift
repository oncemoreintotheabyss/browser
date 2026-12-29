/// `voice-volume`, `voice-balance`, `voice-rate`, `voice-stress`, and
/// `voice-duration`, how loud, where, how fast, and how stressed an
/// element is spoken:
/// [CSS Speech 1](https://drafts.csswg.org/css-speech-1/#voice-props).
/// All but `voice-duration` inherit. Nothing speaks yet, and `StyleOutput`
/// does not carry them; `voice-volume` and `voice-rate` are kept as
/// written once they match.
enum VoiceProperties {
  static let volumeProperty = UncarriedProperty(name: "voice-volume", isInherited: true)
  static let balanceProperty = UncarriedProperty(name: "voice-balance", isInherited: true)
  static let rateProperty = UncarriedProperty(name: "voice-rate", isInherited: true)
  static let stressProperty = UncarriedProperty(name: "voice-stress", isInherited: true)
  static let durationProperty = UncarriedProperty(name: "voice-duration", isInherited: false)

  /// `silent | [ [ x-soft | soft | medium | loud | x-loud ] || <decibel> ]`,
  /// initially `medium`.
  static let voiceVolume = PropertyDefinition.uncarriedMatching(volumeProperty) { cursor in
    if cursor.consumeKeyword("silent") { return true }
    let volumes: Set<String> = ["loud", "medium", "soft", "x-loud", "x-soft"]
    return SpeechGrammar.matchesEither(
      &cursor, { SpeechGrammar.matchesKeyword(&$0, volumes) }, SpeechGrammar.matchesDecibel)
  }

  /// `<number> | left | center | right | leftwards | rightwards`,
  /// initially `center`.
  static let voiceBalance = PropertyDefinition.uncarried(balanceProperty) { cursor in
    if let number = cursor.consumeNumber() { return .number(number) }
    let positions: Set<String> = ["center", "left", "leftwards", "right", "rightwards"]
    return ValueGrammar.keyword(&cursor, positions)
  }

  /// `[ normal | x-slow | slow | medium | fast | x-fast ] || <percentage [0,∞]>`,
  /// initially `normal`.
  static let voiceRate = PropertyDefinition.uncarriedMatching(rateProperty) { cursor in
    let rates: Set<String> = ["fast", "medium", "normal", "slow", "x-fast", "x-slow"]
    return SpeechGrammar.matchesEither(
      &cursor, { SpeechGrammar.matchesKeyword(&$0, rates) }, matchesRatePercentage)
  }

  /// `normal | strong | moderate | none | reduced`, initially `normal`.
  static let voiceStress = PropertyDefinition.uncarried(stressProperty) { cursor in
    ValueGrammar.keyword(&cursor, ["moderate", "none", "normal", "reduced", "strong"])
  }

  /// `auto | <time [0s,∞]>`, initially `auto`.
  static let voiceDuration = PropertyDefinition.uncarried(durationProperty) { cursor in
    if cursor.consumeKeyword("auto") { return .keyword("auto") }
    return cursor.consumeTime(range: .nonNegative).map { .times([$0]) }
  }

  /// `<percentage [0,∞]>`: a math function's is clamped when computed.
  private static func matchesRatePercentage(_ cursor: inout ValueCursor) -> Bool {
    if case .percentage(let number) = cursor.next?.tokenKind, number.value < 0 { return false }
    return cursor.consumePercentage() != nil
  }
}
