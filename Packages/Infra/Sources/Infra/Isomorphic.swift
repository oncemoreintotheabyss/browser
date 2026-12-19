/// Infra's isomorphic decode and encode: bytes and code points of the same values.
///
/// https://infra.spec.whatwg.org/#isomorphic-decode
extension Sequence<UInt8> {
  /// Each byte as the code point of the same value.
  ///
  /// https://infra.spec.whatwg.org/#isomorphic-decode
  public func isomorphicDecoded() -> String {
    String(String.UnicodeScalarView(map { Unicode.Scalar($0) }))
  }
}

extension String {
  /// Each code point as the byte of the same value. Infra asserts that none is above
  /// U+00FF; one that is becomes `?` (0x3F) rather than stopping the program.
  ///
  /// https://infra.spec.whatwg.org/#isomorphic-encode
  public func isomorphicEncoded() -> [UInt8] {
    unicodeScalars.map { $0.value <= 0xFF ? UInt8($0.value) : 0x3F }
  }
}
