/// Shift_JIS's encoder: ASCII and U+0080, single-byte half-width katakana,
/// and two-byte JIS X 0208 without the NEC selected IBM extensions, whose
/// characters it encodes as the IBM extensions instead.
///
/// https://encoding.spec.whatwg.org/#shift_jis-encoder
struct ShiftJISEncoder: ScalarEncoder {
  func handle(_ scalar: Unicode.Scalar?) -> EncoderResult {
    guard var scalar else { return .finished }
    switch scalar.value {
    case 0x00...0x80: return .byte(UInt8(scalar.value))
    case 0xA5: return .byte(0x5C)
    case 0x203E: return .byte(0x7E)
    case 0xFF61...0xFF9F: return .byte(UInt8(scalar.value - 0xFF61 + 0xA1))
    case 0x2212: scalar = "\u{FF0D}"
    default: break
    }
    guard let pointer = PointerIndex.shiftJIS.pointer(for: scalar) else { return .error(scalar) }
    let lead = pointer / 188
    let trail = pointer % 188
    let leadOffset = lead < 0x1F ? 0x81 : 0xC1
    let trailOffset = trail < 0x3F ? 0x40 : 0x41
    return .bytes([UInt8(lead + leadOffset), UInt8(trail + trailOffset)])
  }
}
