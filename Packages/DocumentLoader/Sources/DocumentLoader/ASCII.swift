/// The bytes the byte-level algorithms name, and their classes.
enum ASCII {
  static let apostrophe: UInt8 = 0x27
  static let equalsSign: UInt8 = 0x3D
  static let greaterThan: UInt8 = 0x3E
  static let hyphen: UInt8 = 0x2D
  static let lessThan: UInt8 = 0x3C
  static let quotationMark: UInt8 = 0x22
  static let solidus: UInt8 = 0x2F

  /// 0x09 (HT), 0x0A (LF), 0x0C (FF), 0x0D (CR), or 0x20 (SP).
  static func isWhitespace(_ byte: UInt8) -> Bool {
    switch byte {
    case 0x09, 0x0A, 0x0C, 0x0D, 0x20: true
    default: false
    }
  }

  /// 0x41 (A) to 0x5A (Z).
  static func isUppercaseLetter(_ byte: UInt8) -> Bool {
    (0x41...0x5A).contains(byte)
  }

  /// 0x41 (A) to 0x5A (Z) or 0x61 (a) to 0x7A (z).
  static func isLetter(_ byte: UInt8) -> Bool {
    isUppercaseLetter(byte) || (0x61...0x7A).contains(byte)
  }

  static func lowercased(_ byte: UInt8) -> UInt8 {
    isUppercaseLetter(byte) ? byte + 0x20 : byte
  }

  /// `text` with A to Z lowercased and every other code point left alone.
  static func lowercased(_ text: String) -> String {
    var lowercased = String.UnicodeScalarView()
    for scalar in text.unicodeScalars {
      let isUppercase = scalar.isASCII && isUppercaseLetter(UInt8(scalar.value))
      lowercased.append(isUppercase ? Unicode.Scalar(UInt8(scalar.value) + 0x20) : scalar)
    }
    return String(lowercased)
  }
}
