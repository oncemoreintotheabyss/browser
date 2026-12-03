/// The shared UTF-16 decoder, used for both UTF-16BE and UTF-16LE.
///
/// An unpaired surrogate is an error, so the output never contains one.
///
/// https://encoding.spec.whatwg.org/#shared-utf-16-decoder
struct UTF16Decoder: ByteDecoder {
  let isBigEndian: Bool

  private var leadingByte: UInt8?
  private var leadingSurrogate: UInt16?

  init(isBigEndian: Bool) {
    self.isBigEndian = isBigEndian
  }

  mutating func handle(_ byte: UInt8?, restored: inout RestoredBytes) -> DecoderResult {
    guard let byte else {
      guard leadingByte == nil, leadingSurrogate == nil else {
        leadingByte = nil
        leadingSurrogate = nil
        return .error
      }
      return .finished
    }

    guard let firstByte = leadingByte else {
      leadingByte = byte
      return .continue
    }
    leadingByte = nil

    let codeUnit =
      isBigEndian
      ? (UInt16(firstByte) << 8) | UInt16(byte)
      : (UInt16(byte) << 8) | UInt16(firstByte)

    if let leadingSurrogate {
      self.leadingSurrogate = nil
      if UTF16.isTrailSurrogate(codeUnit) {
        return scalar(leadingSurrogate: leadingSurrogate, trailingSurrogate: codeUnit)
      }
      let highByte = UInt8(codeUnit >> 8)
      let lowByte = UInt8(codeUnit & 0x00FF)
      restored.restore(isBigEndian ? [highByte, lowByte] : [lowByte, highByte])
      return .error
    }

    if UTF16.isLeadSurrogate(codeUnit) {
      leadingSurrogate = codeUnit
      return .continue
    }
    if UTF16.isTrailSurrogate(codeUnit) { return .error }

    guard let scalar = Unicode.Scalar(codeUnit) else { return .error }
    return .scalar(scalar)
  }

  /// https://infra.spec.whatwg.org/#scalar-value-from-surrogates
  private func scalar(leadingSurrogate: UInt16, trailingSurrogate: UInt16) -> DecoderResult {
    let leadingBits = (UInt32(leadingSurrogate) - 0xD800) << 10
    let trailingBits = UInt32(trailingSurrogate) - 0xDC00
    let value = 0x10000 + leadingBits + trailingBits
    guard let scalar = Unicode.Scalar(value) else { return .error }
    return .scalar(scalar)
  }
}
