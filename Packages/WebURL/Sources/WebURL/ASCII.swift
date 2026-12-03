/// The ASCII code point classes of the Infra Standard that the URL Standard
/// uses. https://infra.spec.whatwg.org/#code-points
enum ASCII {
  /// The value of an ASCII hex digit given as a byte, or nil for any other byte.
  static func hexDigitValue(_ byte: UInt8) -> UInt8? {
    switch byte {
    case 0x30...0x39: byte - 0x30
    case 0x41...0x46: byte - 0x41 + 10
    case 0x61...0x66: byte - 0x61 + 10
    default: nil
    }
  }
}

extension Unicode.Scalar {
  var isASCIIAlpha: Bool {
    ("a"..."z").contains(self) || ("A"..."Z").contains(self)
  }

  var isASCIIAlphanumeric: Bool {
    isASCIIAlpha || isASCIIDigit
  }

  var isASCIIDigit: Bool {
    ("0"..."9").contains(self)
  }

  var isASCIIHexDigit: Bool {
    isASCIIDigit || ("a"..."f").contains(self) || ("A"..."F").contains(self)
  }

  /// U+0009 TAB, U+000A LF, or U+000D CR.
  var isASCIITabOrNewline: Bool {
    self == "\t" || self == "\n" || self == "\r"
  }

  /// A C0 control (U+0000 to U+001F) or U+0020 SPACE.
  var isC0ControlOrSpace: Bool {
    value <= 0x20
  }

  /// The ASCII lowercase form of this scalar; other scalars are unchanged.
  var asciiLowercased: Unicode.Scalar {
    ("A"..."Z").contains(self) ? Unicode.Scalar(UInt8(value) + 0x20) : self
  }
}
