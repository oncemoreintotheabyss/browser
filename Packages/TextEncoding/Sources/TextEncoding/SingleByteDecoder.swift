/// The decoder shared by all single-byte encodings; they differ only in their index.
///
/// https://encoding.spec.whatwg.org/#single-byte-decoder
struct SingleByteDecoder: ByteDecoder {
  let index: SingleByteIndex

  mutating func handle(_ byte: UInt8?, restored: inout RestoredBytes) -> DecoderResult {
    guard let byte else { return .finished }
    guard byte >= 0x80 else { return .scalar(Unicode.Scalar(byte)) }
    guard let scalar = index.scalar(pointer: Int(byte) - 0x80) else { return .error }
    return .scalar(scalar)
  }
}
