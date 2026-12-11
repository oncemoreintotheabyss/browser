/// x-user-defined's encoder: ASCII, and U+F780 to U+F7FF for bytes 0x80 to 0xFF.
///
/// https://encoding.spec.whatwg.org/#x-user-defined-encoder
struct XUserDefinedEncoder: ScalarEncoder {
  func handle(_ scalar: Unicode.Scalar?) -> EncoderResult {
    guard let scalar else { return .finished }
    if scalar.isASCII { return .byte(UInt8(scalar.value)) }
    guard (0xF780...0xF7FF).contains(scalar.value) else { return .error(scalar) }
    return .byte(UInt8(scalar.value - 0xF780 + 0x80))
  }
}
