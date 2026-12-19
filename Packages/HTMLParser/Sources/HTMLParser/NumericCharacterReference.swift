import Infra

/// What a numeric character reference, such as `&#128;`, stands for: the checks and
/// replacements of the numeric character reference end state
/// (https://html.spec.whatwg.org/multipage/parsing.html#numeric-character-reference-end-state).
struct NumericCharacterReference {
  /// The code point the reference is replaced by.
  var replacement: Unicode.Scalar

  /// The parse error the reference is, if it is one.
  var error: HTMLParseErrorCode?

  /// The code points that references to C1 controls are replaced by: what the bytes mean in
  /// windows-1252.
  private static let controlReplacements: [UInt32: Unicode.Scalar] = [
    0x80: "\u{20AC}",
    0x82: "\u{201A}",
    0x83: "\u{0192}",
    0x84: "\u{201E}",
    0x85: "\u{2026}",
    0x86: "\u{2020}",
    0x87: "\u{2021}",
    0x88: "\u{02C6}",
    0x89: "\u{2030}",
    0x8A: "\u{0160}",
    0x8B: "\u{2039}",
    0x8C: "\u{0152}",
    0x8E: "\u{017D}",
    0x91: "\u{2018}",
    0x92: "\u{2019}",
    0x93: "\u{201C}",
    0x94: "\u{201D}",
    0x95: "\u{2022}",
    0x96: "\u{2013}",
    0x97: "\u{2014}",
    0x98: "\u{02DC}",
    0x99: "\u{2122}",
    0x9A: "\u{0161}",
    0x9B: "\u{203A}",
    0x9C: "\u{0153}",
    0x9E: "\u{017E}",
    0x9F: "\u{0178}",
  ]

  /// `code` is the number written in the reference. Anything above U+10FFFF is out of range.
  init(code: UInt32) {
    if code == 0 {
      self.init(replacedWithError: "null-character-reference")
    } else if code > 0x10FFFF {
      self.init(replacedWithError: "character-reference-outside-unicode-range")
    } else if let scalar = Unicode.Scalar(code) {
      self.init(scalar)
    } else {
      self.init(replacedWithError: "surrogate-character-reference")
    }
  }

  private init(replacedWithError error: HTMLParseErrorCode) {
    replacement = .replacementCharacter
    self.error = error
  }

  private init(_ scalar: Unicode.Scalar) {
    replacement = scalar
    if scalar.isNoncharacter {
      error = "noncharacter-character-reference"
    } else if scalar == "\r" || (scalar.isControl && !scalar.isHTMLWhitespace) {
      error = "control-character-reference"
      replacement = Self.controlReplacements[scalar.value] ?? scalar
    }
  }
}
