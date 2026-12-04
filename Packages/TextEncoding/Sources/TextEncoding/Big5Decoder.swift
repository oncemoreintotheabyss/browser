/// Big5's decoder. The index includes the Hong Kong Supplementary Character
/// Set, and four pointers decode to two code points each.
///
/// https://encoding.spec.whatwg.org/#big5-decoder
struct Big5Decoder: ByteDecoder {
  private var leading: UInt8 = 0x00

  mutating func handle(_ byte: UInt8?, restored: inout RestoredBytes) -> DecoderResult {
    guard let byte else {
      guard leading != 0x00 else { return .finished }
      leading = 0x00
      return .error
    }

    guard leading == 0x00 else { return handleTrailingByte(byte, restored: &restored) }

    switch byte {
    case 0x00...0x7F:
      return .scalar(Unicode.Scalar(byte))
    case 0x81...0xFE:
      leading = byte
      return .continue
    default:
      return .error
    }
  }

  private mutating func handleTrailingByte(
    _ byte: UInt8,
    restored: inout RestoredBytes
  ) -> DecoderResult {
    let leading = self.leading
    self.leading = 0x00

    var pointer: Int?
    let offset = byte < 0x7F ? 0x40 : 0x62
    if (0x40...0x7E).contains(byte) || (0xA1...0xFE).contains(byte) {
      pointer = (Int(leading) - 0x81) * 157 + (Int(byte) - offset)
    }

    // Indexes hold one code point per pointer, so these four are spelled out.
    switch pointer {
    case 1133: return .twoScalars("\u{00CA}", "\u{0304}")
    case 1135: return .twoScalars("\u{00CA}", "\u{030C}")
    case 1164: return .twoScalars("\u{00EA}", "\u{0304}")
    case 1166: return .twoScalars("\u{00EA}", "\u{030C}")
    default: break
    }

    if let pointer, let scalar = CodePointIndex.big5.scalar(pointer: pointer) {
      return .scalar(scalar)
    }
    if byte < 0x80 { restored.restore(byte) }
    return .error
  }
}
