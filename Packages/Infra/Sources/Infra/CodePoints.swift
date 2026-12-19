/// Infra's classes of code points.
///
/// Surrogates are not here: a `Unicode.Scalar` is a scalar value, never a surrogate, and
/// UTF-16 code units have `UTF16.isLeadSurrogate(_:)` and `UTF16.isTrailSurrogate(_:)`.
///
/// https://infra.spec.whatwg.org/#code-points
extension Unicode.Scalar {
  /// https://infra.spec.whatwg.org/#noncharacter
  public var isNoncharacter: Bool {
    (0xFDD0...0xFDEF).contains(value) || value & 0xFFFE == 0xFFFE
  }

  /// https://infra.spec.whatwg.org/#ascii-tab-or-newline
  public var isASCIITabOrNewline: Bool {
    self == "\t" || self == "\n" || self == "\r"
  }

  /// U+0009 TAB, U+000A LF, U+000C FF, U+000D CR, or U+0020 SPACE.
  ///
  /// https://infra.spec.whatwg.org/#ascii-whitespace
  public var isASCIIWhitespace: Bool {
    self == "\t" || self == "\n" || self == "\u{0C}" || self == "\r" || self == " "
  }

  /// https://infra.spec.whatwg.org/#c0-control
  public var isC0Control: Bool {
    value <= 0x1F
  }

  /// https://infra.spec.whatwg.org/#c0-control-or-space
  public var isC0ControlOrSpace: Bool {
    isC0Control || self == " "
  }

  /// https://infra.spec.whatwg.org/#control
  public var isControl: Bool {
    isC0Control || (0x7F...0x9F).contains(value)
  }

  /// https://infra.spec.whatwg.org/#ascii-digit
  public var isASCIIDigit: Bool {
    ("0"..."9").contains(self)
  }

  /// https://infra.spec.whatwg.org/#ascii-upper-hex-digit
  public var isASCIIUpperHexDigit: Bool {
    isASCIIDigit || ("A"..."F").contains(self)
  }

  /// https://infra.spec.whatwg.org/#ascii-lower-hex-digit
  public var isASCIILowerHexDigit: Bool {
    isASCIIDigit || ("a"..."f").contains(self)
  }

  /// https://infra.spec.whatwg.org/#ascii-hex-digit
  public var isASCIIHexDigit: Bool {
    isASCIIUpperHexDigit || isASCIILowerHexDigit
  }

  /// https://infra.spec.whatwg.org/#ascii-upper-alpha
  public var isASCIIUpperAlpha: Bool {
    ("A"..."Z").contains(self)
  }

  /// https://infra.spec.whatwg.org/#ascii-lower-alpha
  public var isASCIILowerAlpha: Bool {
    ("a"..."z").contains(self)
  }

  /// https://infra.spec.whatwg.org/#ascii-alpha
  public var isASCIIAlpha: Bool {
    isASCIIUpperAlpha || isASCIILowerAlpha
  }

  /// https://infra.spec.whatwg.org/#ascii-alphanumeric
  public var isASCIIAlphanumeric: Bool {
    isASCIIDigit || isASCIIAlpha
  }

  /// This code point in ASCII lowercase: only A to Z change.
  ///
  /// https://infra.spec.whatwg.org/#ascii-lowercase
  public var asciiLowercased: Unicode.Scalar {
    isASCIIUpperAlpha ? Unicode.Scalar(UInt8(value) + 0x20) : self
  }

  /// This code point in ASCII uppercase: only a to z change.
  ///
  /// https://infra.spec.whatwg.org/#ascii-uppercase
  public var asciiUppercased: Unicode.Scalar {
    isASCIILowerAlpha ? Unicode.Scalar(UInt8(value) - 0x20) : self
  }
}
