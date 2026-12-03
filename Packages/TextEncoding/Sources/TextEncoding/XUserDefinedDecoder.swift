/// x-user-defined's decoder: ASCII as itself, and 0x80 to 0xFF as the Private
/// Use code points U+F780 to U+F7FF.
///
/// https://encoding.spec.whatwg.org/#x-user-defined-decoder
struct XUserDefinedDecoder: ByteDecoder {
  mutating func handle(_ byte: UInt8?, restored: inout RestoredBytes) -> DecoderResult {
    guard let byte else { return .finished }
    guard byte >= 0x80 else { return .scalar(Unicode.Scalar(byte)) }
    guard let scalar = Unicode.Scalar(0xF780 + UInt32(byte) - 0x80) else { return .error }
    return .scalar(scalar)
  }
}
