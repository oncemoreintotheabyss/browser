/// ISO-2022-JP's encoder. It switches between ASCII, JIS X 0201 Roman, and
/// JIS X 0208 with escape sequences, and ends in ASCII. Half-width katakana
/// are encoded as their full-width JIS X 0208 counterparts.
///
/// https://encoding.spec.whatwg.org/#iso-2022-jp-encoder
struct ISO2022JPEncoder: ScalarEncoder {
  private enum State {
    case ascii
    case jis0208
    case roman
  }

  private static let toASCII: [UInt8] = [0x1B, 0x28, 0x42]
  private static let toJIS0208: [UInt8] = [0x1B, 0x24, 0x42]
  private static let toRoman: [UInt8] = [0x1B, 0x28, 0x4A]

  private var state = State.ascii

  mutating func handle(_ scalar: Unicode.Scalar?) -> EncoderResult {
    guard let scalar else {
      guard state != .ascii else { return .finished }
      state = .ascii
      return .bytes(Self.toASCII)
    }
    // U+FFFD rather than the scalar value itself, so that the "html" error
    // mode cannot be used to smuggle in an escape sequence.
    if state != .jis0208, [0x0E, 0x0F, 0x1B].contains(scalar.value) { return .error("\u{FFFD}") }
    if state == .ascii, scalar.isASCII { return .byte(UInt8(scalar.value)) }
    if state == .roman, let byte = Self.romanByte(scalar) { return .byte(byte) }
    if scalar.isASCII { return switchState(to: .ascii) }
    if scalar.value == 0xA5 || scalar.value == 0x203E { return switchState(to: .roman) }
    return handleJIS0208(scalar)
  }

  /// The byte of `scalar` in JIS X 0201 Roman, which is ASCII with the yen
  /// sign and overline in place of the backslash and tilde.
  private static func romanByte(_ scalar: Unicode.Scalar) -> UInt8? {
    switch scalar.value {
    case 0x5C, 0x7E: nil
    case 0x00...0x7F: UInt8(scalar.value)
    case 0xA5: 0x5C
    case 0x203E: 0x7E
    default: nil
    }
  }

  private mutating func handleJIS0208(_ scalar: Unicode.Scalar) -> EncoderResult {
    var scalar = scalar
    if scalar.value == 0x2212 { scalar = "\u{FF0D}" }
    if (0xFF61...0xFF9F).contains(scalar.value),
      let fullWidth = CodePointIndex.iso2022JPKatakana.scalar(pointer: Int(scalar.value - 0xFF61))
    {
      scalar = fullWidth
    }
    guard let pointer = PointerIndex.jis0208.pointer(for: scalar) else {
      // Back to ASCII first, so the "html" error mode's character reference
      // is written in ASCII.
      if state == .jis0208 { return switchState(to: .ascii) }
      return .error(scalar)
    }
    if state != .jis0208 { return switchState(to: .jis0208) }
    return .bytes([UInt8(pointer / 94 + 0x21), UInt8(pointer % 94 + 0x21)])
  }

  /// Emits the escape sequence to `newState` and has the scalar value handled
  /// again in it.
  private mutating func switchState(to newState: State) -> EncoderResult {
    state = newState
    switch newState {
    case .ascii: return .bytesThenRestore(Self.toASCII)
    case .jis0208: return .bytesThenRestore(Self.toJIS0208)
    case .roman: return .bytesThenRestore(Self.toRoman)
    }
  }
}
