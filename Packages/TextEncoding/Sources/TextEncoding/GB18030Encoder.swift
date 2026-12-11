/// gb18030's encoder, which is also GBK's: GBK has no four-byte sequences,
/// and encodes the euro sign as the single byte 0x80.
///
/// https://encoding.spec.whatwg.org/#gb18030-encoder
struct GB18030Encoder: ScalarEncoder {
  /// Whether this is GBK's encoder.
  let isGBK: Bool

  /// Private-use code points that GB18030-2005 encoded with two bytes and
  /// GB18030-2022 maps elsewhere; the encoder keeps the 2005 bytes.
  private static let privateUseBytes: [UInt32: [UInt8]] = [
    0xE78D: [0xA6, 0xD9],
    0xE78E: [0xA6, 0xDA],
    0xE78F: [0xA6, 0xDB],
    0xE790: [0xA6, 0xDC],
    0xE791: [0xA6, 0xDD],
    0xE792: [0xA6, 0xDE],
    0xE793: [0xA6, 0xDF],
    0xE794: [0xA6, 0xEC],
    0xE795: [0xA6, 0xED],
    0xE796: [0xA6, 0xF3],
    0xE81E: [0xFE, 0x59],
    0xE826: [0xFE, 0x61],
    0xE82B: [0xFE, 0x66],
    0xE82C: [0xFE, 0x67],
    0xE832: [0xFE, 0x6D],
    0xE843: [0xFE, 0x7E],
    0xE854: [0xFE, 0x90],
    0xE864: [0xFE, 0xA0],
  ]

  func handle(_ scalar: Unicode.Scalar?) -> EncoderResult {
    guard let scalar else { return .finished }
    if scalar.isASCII { return .byte(UInt8(scalar.value)) }
    // Index gb18030 maps 0xA3 0xA0 to U+3000 rather than U+E5E5, so U+E5E5
    // cannot round-trip.
    if scalar.value == 0xE5E5 { return .error(scalar) }
    if isGBK, scalar.value == 0x20AC { return .byte(0x80) }
    if let bytes = Self.privateUseBytes[scalar.value] { return .bytes(bytes) }
    if let pointer = PointerIndex.gb18030.pointer(for: scalar) {
      let trail = pointer % 190
      let offset = trail < 0x3F ? 0x40 : 0x41
      return .bytes([UInt8(pointer / 190 + 0x81), UInt8(trail + offset)])
    }
    if isGBK { return .error(scalar) }
    return Self.fourBytes(pointer: GB18030Ranges.pointer(for: scalar))
  }

  /// The four-byte sequence of a pointer of index gb18030 ranges.
  private static func fourBytes(pointer: Int) -> EncoderResult {
    let byte1 = pointer / (10 * 126 * 10)
    let byte2 = pointer % (10 * 126 * 10) / (10 * 126)
    let byte3 = pointer % (10 * 126) / 10
    let byte4 = pointer % 10
    return .bytes([
      UInt8(byte1 + 0x81), UInt8(byte2 + 0x30), UInt8(byte3 + 0x81), UInt8(byte4 + 0x30),
    ])
  }
}
