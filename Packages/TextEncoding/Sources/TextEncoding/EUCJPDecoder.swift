/// EUC-JP's decoder: ASCII, two-byte JIS X 0208, half-width katakana after
/// 0x8E, and three-byte JIS X 0212 after 0x8F.
///
/// https://encoding.spec.whatwg.org/#euc-jp-decoder
struct EUCJPDecoder: ByteDecoder {
  private var isJIS0212 = false
  private var leading: UInt8 = 0x00

  mutating func handle(_ byte: UInt8?, restored: inout RestoredBytes) -> DecoderResult {
    guard let byte else {
      guard leading != 0x00 else { return .finished }
      leading = 0x00
      return .error
    }

    if leading == 0x8E, (0xA1...0xDF).contains(byte) {
      leading = 0x00
      return scalarOrError(0xFF61 - 0xA1 + UInt32(byte))
    }
    if leading == 0x8F, (0xA1...0xFE).contains(byte) {
      isJIS0212 = true
      leading = byte
      return .continue
    }
    if leading != 0x00 { return handleTrailingByte(byte, restored: &restored) }

    switch byte {
    case 0x00...0x7F:
      return .scalar(Unicode.Scalar(byte))
    case 0x8E, 0x8F, 0xA1...0xFE:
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

    var scalar: Unicode.Scalar?
    if (0xA1...0xFE).contains(leading), (0xA1...0xFE).contains(byte) {
      let pointer = (Int(leading) - 0xA1) * 94 + Int(byte) - 0xA1
      let index = isJIS0212 ? CodePointIndex.jis0212 : CodePointIndex.jis0208
      scalar = index.scalar(pointer: pointer)
    }
    isJIS0212 = false

    if let scalar { return .scalar(scalar) }
    if byte < 0x80 { restored.restore(byte) }
    return .error
  }

  private func scalarOrError(_ codePoint: UInt32) -> DecoderResult {
    guard let scalar = Unicode.Scalar(codePoint) else { return .error }
    return .scalar(scalar)
  }
}
