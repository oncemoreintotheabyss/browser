/// Bytes as they cross between native functions and the binding scripts: a string with one
/// code point per byte, U+0000 to U+00FF, as header values are.
enum ByteString {
  static func bytes(of byteString: String) -> [UInt8] {
    byteString.unicodeScalars.map { UInt8(truncatingIfNeeded: $0.value) }
  }

  static func string(of bytes: [UInt8]) -> String {
    String(String.UnicodeScalarView(bytes.map { Unicode.Scalar($0) }))
  }
}
