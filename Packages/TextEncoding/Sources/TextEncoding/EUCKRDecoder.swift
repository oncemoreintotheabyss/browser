/// EUC-KR's decoder. The index is KS X 1001 with the Unified Hangul Code
/// extension, known together as Windows code page 949.
///
/// https://encoding.spec.whatwg.org/#euc-kr-decoder
struct EUCKRDecoder: ByteDecoder {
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
    if (0x41...0xFE).contains(byte) {
      pointer = (Int(leading) - 0x81) * 190 + (Int(byte) - 0x41)
    }
    if let pointer, let scalar = CodePointIndex.eucKR.scalar(pointer: pointer) {
      return .scalar(scalar)
    }
    if byte < 0x80 { restored.restore(byte) }
    return .error
  }
}
