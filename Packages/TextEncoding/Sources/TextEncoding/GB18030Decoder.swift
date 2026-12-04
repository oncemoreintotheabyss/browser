/// gb18030's decoder, which is also GBK's decoder.
///
/// Sequences are one byte (ASCII, and 0x80 for the euro sign), two bytes
/// (index gb18030), or four bytes (index gb18030 ranges).
///
/// https://encoding.spec.whatwg.org/#gb18030-decoder
struct GB18030Decoder: ByteDecoder {
  private var first: UInt8 = 0x00
  private var second: UInt8 = 0x00
  private var third: UInt8 = 0x00

  mutating func handle(_ byte: UInt8?, restored: inout RestoredBytes) -> DecoderResult {
    guard let byte else {
      guard first != 0x00 || second != 0x00 || third != 0x00 else { return .finished }
      first = 0x00
      second = 0x00
      third = 0x00
      return .error
    }

    if third != 0x00 { return handleFourthByte(byte, restored: &restored) }
    if second != 0x00 { return handleThirdByte(byte, restored: &restored) }
    if first != 0x00 { return handleSecondByte(byte, restored: &restored) }

    switch byte {
    case 0x00...0x7F:
      return .scalar(Unicode.Scalar(byte))
    case 0x80:
      return .scalar("\u{20AC}")
    case 0x81...0xFE:
      first = byte
      return .continue
    default:
      return .error
    }
  }

  private mutating func handleFourthByte(
    _ byte: UInt8,
    restored: inout RestoredBytes
  ) -> DecoderResult {
    guard (0x30...0x39).contains(byte) else {
      restored.restore([second, third, byte])
      first = 0x00
      second = 0x00
      third = 0x00
      return .error
    }

    let firstPart = (Int(first) - 0x81) * (10 * 126 * 10)
    let secondPart = (Int(second) - 0x30) * (10 * 126)
    let thirdPart = (Int(third) - 0x81) * 10
    let pointer = firstPart + secondPart + thirdPart + Int(byte) - 0x30
    first = 0x00
    second = 0x00
    third = 0x00
    guard let scalar = GB18030Ranges.scalar(pointer: pointer) else { return .error }
    return .scalar(scalar)
  }

  private mutating func handleThirdByte(
    _ byte: UInt8,
    restored: inout RestoredBytes
  ) -> DecoderResult {
    guard (0x81...0xFE).contains(byte) else {
      restored.restore([second, byte])
      first = 0x00
      second = 0x00
      return .error
    }
    third = byte
    return .continue
  }

  private mutating func handleSecondByte(
    _ byte: UInt8,
    restored: inout RestoredBytes
  ) -> DecoderResult {
    if (0x30...0x39).contains(byte) {
      second = byte
      return .continue
    }

    let leading = first
    first = 0x00
    var pointer: Int?
    let offset = byte < 0x7F ? 0x40 : 0x41
    if (0x40...0x7E).contains(byte) || (0x80...0xFE).contains(byte) {
      pointer = (Int(leading) - 0x81) * 190 + (Int(byte) - offset)
    }
    if let pointer, let scalar = CodePointIndex.gb18030.scalar(pointer: pointer) {
      return .scalar(scalar)
    }
    if byte < 0x80 { restored.restore(byte) }
    return .error
  }
}
