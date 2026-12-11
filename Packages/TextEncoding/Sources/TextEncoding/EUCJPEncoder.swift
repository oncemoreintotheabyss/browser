/// EUC-JP's encoder: ASCII, half-width katakana after 0x8E, and two-byte
/// JIS X 0208. It never produces JIS X 0212, which the decoder accepts.
///
/// https://encoding.spec.whatwg.org/#euc-jp-encoder
struct EUCJPEncoder: ScalarEncoder {
  func handle(_ scalar: Unicode.Scalar?) -> EncoderResult {
    guard var scalar else { return .finished }
    switch scalar.value {
    case 0x00...0x7F: return .byte(UInt8(scalar.value))
    case 0xA5: return .byte(0x5C)
    case 0x203E: return .byte(0x7E)
    case 0xFF61...0xFF9F: return .bytes([0x8E, UInt8(scalar.value - 0xFF61 + 0xA1)])
    case 0x2212: scalar = "\u{FF0D}"
    default: break
    }
    guard let pointer = PointerIndex.jis0208.pointer(for: scalar) else { return .error(scalar) }
    return .bytes([UInt8(pointer / 94 + 0xA1), UInt8(pointer % 94 + 0xA1)])
  }
}
