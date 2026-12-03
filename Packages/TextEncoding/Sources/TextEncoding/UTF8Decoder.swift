/// UTF-8's decoder.
///
/// The boundaries make it reject overlong forms, surrogates, and code points
/// above U+10FFFF at the first byte that cannot continue a valid sequence, so
/// a malformed sequence becomes one U+FFFD per maximal subpart.
///
/// https://encoding.spec.whatwg.org/#utf-8-decoder
struct UTF8Decoder: ByteDecoder {
  private var codePoint: UInt32 = 0
  private var bytesSeen = 0
  private var bytesNeeded = 0
  private var lowerBoundary: UInt8 = 0x80
  private var upperBoundary: UInt8 = 0xBF

  mutating func handle(_ byte: UInt8?, restored: inout RestoredBytes) -> DecoderResult {
    guard let byte else {
      guard bytesNeeded == 0 else {
        bytesNeeded = 0
        return .error
      }
      return .finished
    }

    guard bytesNeeded != 0 else { return handleLeadByte(byte) }

    guard (lowerBoundary...upperBoundary).contains(byte) else {
      reset()
      restored.restore(byte)
      return .error
    }

    lowerBoundary = 0x80
    upperBoundary = 0xBF
    codePoint = (codePoint << 6) | UInt32(byte & 0x3F)
    bytesSeen += 1
    guard bytesSeen == bytesNeeded else { return .continue }

    let decodedCodePoint = codePoint
    reset()
    guard let scalar = Unicode.Scalar(decodedCodePoint) else { return .error }
    return .scalar(scalar)
  }

  private mutating func handleLeadByte(_ byte: UInt8) -> DecoderResult {
    switch byte {
    case 0x00...0x7F:
      return .scalar(Unicode.Scalar(byte))
    case 0xC2...0xDF:
      bytesNeeded = 1
      codePoint = UInt32(byte & 0x1F)
    case 0xE0...0xEF:
      if byte == 0xE0 { lowerBoundary = 0xA0 }
      if byte == 0xED { upperBoundary = 0x9F }
      bytesNeeded = 2
      codePoint = UInt32(byte & 0xF)
    case 0xF0...0xF4:
      if byte == 0xF0 { lowerBoundary = 0x90 }
      if byte == 0xF4 { upperBoundary = 0x8F }
      bytesNeeded = 3
      codePoint = UInt32(byte & 0x7)
    default:
      return .error
    }
    return .continue
  }

  private mutating func reset() {
    codePoint = 0
    bytesNeeded = 0
    bytesSeen = 0
    lowerBoundary = 0x80
    upperBoundary = 0xBF
  }
}
