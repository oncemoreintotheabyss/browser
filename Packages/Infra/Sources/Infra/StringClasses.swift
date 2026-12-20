/// Infra's ASCII strings and isomorphic strings: strings whose code points all fall in a range.
///
/// "Scalar value string" is not here: a `String` cannot hold a surrogate, so every `String`
/// is one. UTF-16 code units, which can, have `isScalarValueString`.
///
/// https://infra.spec.whatwg.org/#ascii-string
extension String {
  /// Whether every code point is an ASCII code point. It checks UTF-8 bytes, which gives the
  /// same answer: every byte of any other code point is 0x80 or above.
  ///
  /// https://infra.spec.whatwg.org/#ascii-string
  @inlinable public var isASCIIString: Bool { utf8.allSatisfy { $0 < 0x80 } }

  /// Whether every code point is in the range U+0000 to U+00FF, inclusive.
  ///
  /// https://infra.spec.whatwg.org/#isomorphic-string
  public var isIsomorphicString: Bool { unicodeScalars.allSatisfy { $0.value <= 0xFF } }
}
