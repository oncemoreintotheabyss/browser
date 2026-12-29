import CSSParser

/// The value grammars the speech properties share:
/// [CSS Speech 1](https://drafts.csswg.org/css-speech-1/).
/// Each matches and consumes, or leaves the cursor where it was.
/// Decibels, semitones, and frequencies are matched as dimensions written
/// out, not as math functions: no other CSS value has the first two units,
/// and nothing here resolves a math function of the third.
enum SpeechGrammar {
  /// One of `keywords`, in any case.
  static func matchesKeyword(_ cursor: inout ValueCursor, _ keywords: Set<String>) -> Bool {
    ValueGrammar.keyword(&cursor, keywords) != nil
  }

  /// `<decibel>`: a `<number>` with the unit `dB`, section 6.2.
  static func matchesDecibel(_ cursor: inout ValueCursor) -> Bool {
    matchesDimension(&cursor, unit: "db", allowsNegative: true)
  }

  /// `<semitones>`: a `<number>` with the unit `st`, section 9.3.
  static func matchesSemitones(_ cursor: inout ValueCursor) -> Bool {
    matchesDimension(&cursor, unit: "st", allowsNegative: true)
  }

  /// `<frequency [0Hz,∞]>`: a dimension in `Hz` or `kHz`.
  static func matchesFrequency(_ cursor: inout ValueCursor) -> Bool {
    guard case .dimension(let number, let unit) = cursor.next?.tokenKind, number.value >= 0,
      DimensionUnit.canonical(unit)?.type == .frequency
    else { return false }
    _ = cursor.consume()
    return true
  }

  /// `<url>`: `url(...)` written as a URL token, or `url()` or `src()`
  /// with a string.
  static func matchesURL(_ cursor: inout ValueCursor) -> Bool {
    switch cursor.next {
    case .token(let token):
      guard case .url = token.kind else { return false }
    case .function(let function):
      guard ["src", "url"].contains(function.name.lowercased()),
        case .string = ValueCursor(function.value).next?.tokenKind
      else { return false }
    default:
      return false
    }
    _ = cursor.consume()
    return true
  }

  /// Whether `matches` matches, consuming what it matched only when it
  /// does.
  static func attempt(
    _ cursor: inout ValueCursor, _ matches: (inout ValueCursor) -> Bool
  ) -> Bool {
    var copy = cursor
    guard matches(&copy) else { return false }
    cursor = copy
    return true
  }

  /// `a || b`: one of the two or both, in either order.
  static func matchesEither(
    _ cursor: inout ValueCursor,
    _ first: (inout ValueCursor) -> Bool,
    _ second: (inout ValueCursor) -> Bool
  ) -> Bool {
    if first(&cursor) {
      _ = second(&cursor)
      return true
    }
    guard second(&cursor) else { return false }
    _ = first(&cursor)
    return true
  }

  private static func matchesDimension(
    _ cursor: inout ValueCursor, unit expected: String, allowsNegative: Bool
  ) -> Bool {
    guard case .dimension(let number, let unit) = cursor.next?.tokenKind,
      unit.asciiLowercased() == expected, allowsNegative || number.value >= 0
    else { return false }
    _ = cursor.consume()
    return true
  }
}
