/// Infra's ASCII encode and decode: isomorphic encode and decode of ASCII only, where they
/// give the same result as UTF-8 encode and decode.
///
/// Infra asserts that the input is ASCII. Input that is not is replaced rather than stopping
/// the program: a code point becomes `?` (0x3F), as in isomorphic encode, and a byte becomes
/// U+FFFD, as a stray byte does in UTF-8 decode.
///
/// https://infra.spec.whatwg.org/#ascii-encode
extension Sequence<UInt8> {
  /// Each ASCII byte as the code point of the same value.
  ///
  /// https://infra.spec.whatwg.org/#ascii-decode
  public func asciiDecoded() -> String {
    String(String.UnicodeScalarView(map { $0 < 0x80 ? Unicode.Scalar($0) : "\u{FFFD}" }))
  }
}

extension String {
  /// Each ASCII code point as the byte of the same value.
  ///
  /// https://infra.spec.whatwg.org/#ascii-encode
  public func asciiEncoded() -> [UInt8] {
    unicodeScalars.map { $0.isASCII ? UInt8($0.value) : 0x3F }
  }
}
