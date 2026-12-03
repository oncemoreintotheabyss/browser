/// Shift_JIS's decoder: ASCII and 0x80 as themselves, single-byte half-width
/// katakana, two-byte JIS X 0208, and the Windows end-user-defined characters
/// as Private Use code points.
///
/// https://encoding.spec.whatwg.org/#shift_jis-decoder
struct ShiftJISDecoder: ByteDecoder {
  private var leading: UInt8 = 0x00

  mutating func handle(_ byte: UInt8?, restored: inout RestoredBytes) -> DecoderResult {
    guard let byte else {
      guard leading != 0x00 else { return .finished }
      leading = 0x00
      return .error
    }

    guard leading == 0x00 else { return handleTrailingByte(byte, restored: &restored) }

    switch byte {
    case 0x00...0x80:
      return .scalar(Unicode.Scalar(byte))
    case 0xA1...0xDF:
      return scalarOrError(0xFF61 - 0xA1 + UInt32(byte))
    case 0x81...0x9F, 0xE0...0xFC:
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
    let offset = byte < 0x7F ? 0x40 : 0x41
    let leadingOffset = leading < 0xA0 ? 0x81 : 0xC1
    if (0x40...0x7E).contains(byte) || (0x80...0xFC).contains(byte) {
      pointer = (Int(leading) - leadingOffset) * 188 + Int(byte) - offset
    }

    // Interoperable legacy from Windows known as EUDC.
    if let pointer, (8836...10715).contains(pointer) {
      return scalarOrError(UInt32(0xE000 - 8836 + pointer))
    }

    if let pointer, let scalar = CodePointIndex.jis0208.scalar(pointer: pointer) {
      return .scalar(scalar)
    }
    if byte < 0x80 { restored.restore(byte) }
    return .error
  }

  private func scalarOrError(_ codePoint: UInt32) -> DecoderResult {
    guard let scalar = Unicode.Scalar(codePoint) else { return .error }
    return .scalar(scalar)
  }
}
