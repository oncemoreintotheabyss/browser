/// EUC-KR's encoder.
///
/// https://encoding.spec.whatwg.org/#euc-kr-encoder
struct EUCKREncoder: ScalarEncoder {
  func handle(_ scalar: Unicode.Scalar?) -> EncoderResult {
    guard let scalar else { return .finished }
    if scalar.isASCII { return .byte(UInt8(scalar.value)) }
    guard let pointer = PointerIndex.eucKR.pointer(for: scalar) else { return .error(scalar) }
    return .bytes([UInt8(pointer / 190 + 0x81), UInt8(pointer % 190 + 0x41)])
  }
}
