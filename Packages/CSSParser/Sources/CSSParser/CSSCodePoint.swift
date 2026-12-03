// The code point classes of CSS Syntax Level 3, section 4.2 "Definitions".
//
// They are asked of code points that have been through input preprocessing,
// so a newline is only ever U+000A.

extension Unicode.Scalar {
  /// "digit": U+0030 to U+0039.
  var isDigit: Bool { "0"..."9" ~= self }

  /// "hex digit": a digit, or A to F in either case.
  var isHexDigit: Bool { hexDigitValue != nil }

  /// The number a hex digit stands for, or `nil` for any other code point.
  var hexDigitValue: UInt32? {
    switch self {
    case "0"..."9": value - 0x30
    case "A"..."F": value - 0x41 + 10
    case "a"..."f": value - 0x61 + 10
    default: nil
    }
  }

  /// "letter": A to Z in either case.
  var isLetter: Bool { "a"..."z" ~= self || "A"..."Z" ~= self }

  /// "newline": U+000A.
  var isNewline: Bool { self == "\n" }

  /// "whitespace": a newline, a tab, or a space.
  var isWhitespace: Bool { self == " " || self == "\n" || self == "\t" }

  /// "non-printable code point".
  var isNonPrintable: Bool {
    switch value {
    case 0x00...0x08, 0x0B, 0x0E...0x1F, 0x7F: true
    default: false
    }
  }

  /// "non-ASCII ident code point".
  var isNonASCIIIdent: Bool {
    switch value {
    case 0xB7, 0xC0...0xD6, 0xD8...0xF6, 0xF8...0x37D, 0x37F...0x1FFF: true
    case 0x200C, 0x200D, 0x203F, 0x2040, 0x2070...0x218F, 0x2C00...0x2FEF: true
    case 0x3001...0xD7FF, 0xF900...0xFDCF, 0xFDF0...0xFFFD: true
    default: value >= 0x10000
    }
  }

  /// "ident-start code point": a letter, a non-ASCII ident code point, or `_`.
  var isIdentStart: Bool {
    isASCII ? isLetter || self == "_" : isNonASCIIIdent
  }

  /// "ident code point": an ident-start code point, a digit, or `-`.
  var isIdent: Bool { isIdentStart || isDigit || self == "-" }
}

/// The same classes for a code point that may be the EOF code point (`nil`),
/// which belongs to none of them.
extension Unicode.Scalar? {
  var isDigit: Bool { self?.isDigit ?? false }
  var isHexDigit: Bool { self?.isHexDigit ?? false }
  var isIdent: Bool { self?.isIdent ?? false }
  var isIdentStart: Bool { self?.isIdentStart ?? false }
  var isNewline: Bool { self?.isNewline ?? false }
  var isNonPrintable: Bool { self?.isNonPrintable ?? false }
  var isWhitespace: Bool { self?.isWhitespace ?? false }
}
