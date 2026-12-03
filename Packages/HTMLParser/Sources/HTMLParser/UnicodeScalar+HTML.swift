/// Code point classes from the Infra standard (https://infra.spec.whatwg.org/#code-points)
/// that the tokenizer tests against.
extension Unicode.Scalar {
  static let replacementCharacter: Unicode.Scalar = "\u{FFFD}"

  var isASCIIUpperAlpha: Bool { "A"..."Z" ~= self }

  var isASCIILowerAlpha: Bool { "a"..."z" ~= self }

  var isASCIIAlpha: Bool { isASCIIUpperAlpha || isASCIILowerAlpha }

  var isASCIIDigit: Bool { "0"..."9" ~= self }

  var isASCIIAlphanumeric: Bool { isASCIIAlpha || isASCIIDigit }

  var isASCIIHexDigit: Bool { isASCIIDigit || "A"..."F" ~= self || "a"..."f" ~= self }

  /// Tab, line feed, form feed, or space. Carriage return never reaches the tokenizer.
  var isHTMLWhitespace: Bool { self == " " || self == "\n" || self == "\t" || self == "\u{C}" }

  /// The lowercase version of an ASCII upper alpha; any other code point is returned as is.
  var asciiLowercased: Unicode.Scalar {
    isASCIIUpperAlpha ? Unicode.Scalar(UInt8(value) + 0x20) : self
  }

  /// A noncharacter: U+FDD0 through U+FDEF, or any code point ending in FFFE or FFFF.
  var isNoncharacter: Bool {
    (0xFDD0...0xFDEF).contains(value) || (value & 0xFFFE) == 0xFFFE
  }

  /// A C0 control or a code point in U+007F through U+009F.
  var isControl: Bool { value <= 0x1F || (0x7F...0x9F).contains(value) }
}
