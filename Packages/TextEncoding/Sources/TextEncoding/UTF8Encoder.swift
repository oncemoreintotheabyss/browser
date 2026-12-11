/// UTF-8's encoder.
///
/// https://encoding.spec.whatwg.org/#utf-8-encoder
struct UTF8Encoder: ScalarEncoder {
  func handle(_ scalar: Unicode.Scalar?) -> EncoderResult {
    guard let scalar else { return .finished }
    if scalar.isASCII { return .byte(UInt8(scalar.value)) }
    return .bytes(Array(String(scalar).utf8))
  }
}
