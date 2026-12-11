/// Big5's encoder. It does not produce the Hong Kong Supplementary Character
/// Set extensions, which the decoder accepts.
///
/// https://encoding.spec.whatwg.org/#big5-encoder
struct Big5Encoder: ScalarEncoder {
  func handle(_ scalar: Unicode.Scalar?) -> EncoderResult {
    guard let scalar else { return .finished }
    if scalar.isASCII { return .byte(UInt8(scalar.value)) }
    guard let pointer = PointerIndex.big5.pointer(for: scalar) else { return .error(scalar) }
    let trail = pointer % 157
    let offset = trail < 0x3F ? 0x40 : 0x62
    return .bytes([UInt8(pointer / 157 + 0x81), UInt8(trail + offset)])
  }
}
