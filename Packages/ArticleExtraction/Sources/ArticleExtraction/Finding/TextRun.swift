import Infra

/// A run of text up to the end of its paragraph, measured as it would show: whitespace
/// collapses, and none counts at either end.
struct TextRun {
  private(set) var length = 0
  private(set) var linked = 0
  private var endsWithSpace = false

  mutating func add(_ text: String, isLinked: Bool) {
    var added = 0
    for scalar in text.unicodeScalars {
      if scalar.isASCIIWhitespace || scalar == "\u{A0}" {
        endsWithSpace = length + added > 0
      } else {
        added += (endsWithSpace ? 1 : 0) + (scalar.isCJK ? 2 : 1)
        endsWithSpace = false
      }
    }
    length += added
    if isLinked { linked += added }
  }

  /// A line break separates words as a space does.
  mutating func addLineBreak() {
    endsWithSpace = length > 0
  }
}

extension Unicode.Scalar {
  /// Whether this is an ideograph, kana, or a Hangul syllable, by the Unicode blocks that
  /// hold them.
  fileprivate var isCJK: Bool {
    switch value {
    case 0x3040...0x30FF, 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xAC00...0xD7AF, 0xF900...0xFAFF,
      0x20000...0x323AF:
      true
    default: false
    }
  }
}
