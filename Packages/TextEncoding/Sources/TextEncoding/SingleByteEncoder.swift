/// The encoder of every legacy single-byte encoding, given its index.
///
/// https://encoding.spec.whatwg.org/#single-byte-encoder
struct SingleByteEncoder: ScalarEncoder {
  let index: SingleByteIndex

  func handle(_ scalar: Unicode.Scalar?) -> EncoderResult {
    guard let scalar else { return .finished }
    if scalar.isASCII { return .byte(UInt8(scalar.value)) }
    // U+FFFF is how the index writes "no code point", so it has no pointer.
    guard scalar.value < UInt32(SingleByteIndex.unmapped),
      let pointer = index.codePoints.firstIndex(of: UInt16(scalar.value))
    else { return .error(scalar) }
    return .byte(UInt8(pointer + 0x80))
  }
}
