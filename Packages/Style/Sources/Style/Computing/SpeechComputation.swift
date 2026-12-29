import CSSParser

/// Computes CSS Speech 1's longhands from their cascaded values, as the
/// spec's "Computed value" lines say: keywords as specified, times in
/// seconds, `voice-balance` a number from -100 to 100.
/// `voice-volume`, `voice-rate`, `voice-pitch`, `voice-range`,
/// `voice-family`, and the cues are kept as written: resolving a pitch or
/// a volume needs a voice, and nothing speaks yet.
///
/// [CSS Speech 1](https://drafts.csswg.org/css-speech-1/)
enum SpeechComputation {
  /// Computes `value` for the longhand `name` into `speech`, against the
  /// parent's values.
  static func compute(
    _ name: String, _ value: DeclaredValue, parent: SpeechValues, into speech: inout SpeechValues
  ) {
    guard let longhand = SpeechValues.longhands[name] else { return }
    switch value {
    case .cssWide(.inherit):
      speech.set(name, to: parent.value(of: name))
    case .cssWide(.unset):
      speech.set(name, to: longhand.isInherited ? parent.value(of: name) : nil)
    case .specified(let specified):
      speech.set(name, to: computed(name, specified, parent: parent))
    default:
      speech.set(name, to: nil)
    }
  }

  private static func computed(
    _ name: String, _ value: SpecifiedValue, parent: SpeechValues
  ) -> String? {
    if name == "voice-balance" { return balance(value, parent: parent) }
    switch value {
    case .keyword(let keyword): return keyword
    case .keywords(let keywords): return keywords.joined(separator: " ")
    case .matched(let components): return written(components)
    case .times(let seconds): return ComputedValueSerialization.times(seconds)
    default: return nil
    }
  }

  /// A value kept as written: its components, without the white space
  /// matching skipped, one space apart, and a comma right after the
  /// component before it.
  private static func written(_ components: [CSSComponentValue]) -> String {
    var text = ""
    for component in components where !component.isWhitespace {
      let isComma = component.tokenKind == .comma
      if !text.isEmpty, !isComma { text += " " }
      text += CSSSerialization.componentValues([component])
    }
    return text
  }

  /// `voice-balance`: `left` is -100, `center` 0, `right` 100, and
  /// `leftwards` and `rightwards` move the parent's 20 either way, all
  /// clamped to -100 and 100.
  private static func balance(_ value: SpecifiedValue, parent: SpeechValues) -> String? {
    let inherited = parent.value(of: "voice-balance").flatMap(Double.init) ?? 0
    let number: Double
    switch value {
    case .number(let specified): number = specified
    case .keyword("left"): number = -100
    case .keyword("center"): number = 0
    case .keyword("right"): number = 100
    case .keyword("leftwards"): number = inherited - 20
    case .keyword("rightwards"): number = inherited + 20
    default: return nil
    }
    return ComputedValueSerialization.number(min(max(number, -100), 100))
  }
}
