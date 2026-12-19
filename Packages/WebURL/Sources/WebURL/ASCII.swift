/// The value of an ASCII hex digit, which the URL Standard's percent-decoding and host
/// parsers need and Infra does not define. The code point classes themselves are Infra's.
enum ASCII {
  /// The value of an ASCII hex digit given as a byte, or nil for any other byte.
  static func hexDigitValue(_ byte: UInt8) -> UInt8? {
    switch byte {
    case 0x30...0x39: byte - 0x30
    case 0x41...0x46: byte - 0x41 + 10
    case 0x61...0x66: byte - 0x61 + 10
    default: nil
    }
  }
}
