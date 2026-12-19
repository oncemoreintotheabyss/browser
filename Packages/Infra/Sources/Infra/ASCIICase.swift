/// Infra's ASCII case operations on strings: only A to Z and a to z change, so letters
/// outside ASCII, such as the Kelvin sign, keep their case.
///
/// They work on UTF-8 bytes, which gives the same result as working on code points: an ASCII
/// letter is one byte, and every byte of any other code point is 0x80 or above. They are
/// inlinable because selector matching and the cascade call them in hot loops.
///
/// https://infra.spec.whatwg.org/#ascii-lowercase
extension String {
  /// https://infra.spec.whatwg.org/#ascii-lowercase
  @inlinable
  public func asciiLowercased() -> String {
    guard utf8.contains(where: \.isASCIIUpperAlphaByte) else { return self }
    return String(decoding: utf8.map(\.byteLowercased), as: UTF8.self)
  }

  /// https://infra.spec.whatwg.org/#ascii-uppercase
  @inlinable
  public func asciiUppercased() -> String {
    guard utf8.contains(where: \.isASCIILowerAlphaByte) else { return self }
    return String(decoding: utf8.map(\.byteUppercased), as: UTF8.self)
  }

  /// Whether this string and `other` are the same once both are ASCII lowercased.
  ///
  /// https://infra.spec.whatwg.org/#ascii-case-insensitive
  @inlinable
  public func isASCIICaseInsensitiveMatch(_ other: String) -> Bool {
    utf8.count == other.utf8.count
      && zip(utf8, other.utf8).allSatisfy { $0.byteLowercased == $1.byteLowercased }
  }

  /// Whether this string and `other` are the same sequence of code points. Swift's `==` is
  /// not that: it calls strings equal that are canonically equivalent, such as U+00C4 and
  /// `A` followed by U+0308.
  ///
  /// https://infra.spec.whatwg.org/#string-is
  @inlinable
  public func isIdentical(to other: String) -> Bool {
    utf8.elementsEqual(other.utf8)
  }
}

extension UInt8 {
  @usableFromInline var isASCIIUpperAlphaByte: Bool { self >= 0x41 && self <= 0x5A }

  @usableFromInline var isASCIILowerAlphaByte: Bool { self >= 0x61 && self <= 0x7A }

  /// This byte, byte-lowercased: 0x41 to 0x5A become 0x61 to 0x7A.
  ///
  /// https://infra.spec.whatwg.org/#byte-lowercase
  @inlinable public var byteLowercased: UInt8 { isASCIIUpperAlphaByte ? self + 0x20 : self }

  /// This byte, byte-uppercased: 0x61 to 0x7A become 0x41 to 0x5A.
  ///
  /// https://infra.spec.whatwg.org/#byte-uppercase
  @inlinable public var byteUppercased: UInt8 { isASCIILowerAlphaByte ? self - 0x20 : self }
}
