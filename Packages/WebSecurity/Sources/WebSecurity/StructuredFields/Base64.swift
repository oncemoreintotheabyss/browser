/// Base64 (RFC 4648 section 4) as RFC 9651 section 4.2.7 reads and section 4.1.8 writes it.
///
/// Decoding refuses any character outside the alphabet and `=`, and padding anywhere but the
/// end, but accepts missing padding and non-zero pad bits, which the RFC says parsers SHOULD NOT
/// reject.
enum Base64 {
  private static let alphabet = Array(
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/".utf8
  )

  static func decode(_ text: ArraySlice<UInt8>) -> [UInt8]? {
    var content = text
    while content.last == ASCII.equals { content.removeLast() }
    guard text.count - content.count <= 2 else { return nil }

    var sextets: [UInt8] = []
    for byte in content {
      guard let value = alphabet.firstIndex(of: byte) else { return nil }

      sextets.append(UInt8(value))
    }
    guard sextets.count % 4 != 1 else { return nil }

    var output: [UInt8] = []
    var bits: UInt32 = 0
    var bitCount = 0
    for sextet in sextets {
      bits = bits << 6 | UInt32(sextet)
      bitCount += 6
      if bitCount >= 8 {
        bitCount -= 8
        output.append(UInt8(truncatingIfNeeded: bits >> UInt32(bitCount)))
      }
    }
    return output
  }

  static func encode(_ bytes: [UInt8]) -> String {
    var output = ""
    var index = 0
    while index < bytes.count {
      let chunk = bytes[index..<min(index + 3, bytes.count)]
      var value: UInt32 = 0
      for byte in chunk { value = value << 8 | UInt32(byte) }
      value <<= UInt32(8 * (3 - chunk.count))
      for sextet in 0...chunk.count {
        let shift = UInt32(18 - 6 * sextet)
        output.unicodeScalars.append(Unicode.Scalar(alphabet[Int(value >> shift & 0x3F)]))
      }
      output += String(repeating: "=", count: 3 - chunk.count)
      index += 3
    }
    return output
  }
}
