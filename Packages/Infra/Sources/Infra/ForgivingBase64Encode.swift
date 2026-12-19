extension ForgivingBase64 {
  /// Infra's "forgiving-base64 encode": `data` in RFC 4648's base64, with padding.
  ///
  /// https://infra.spec.whatwg.org/#forgiving-base64-encode
  public static func encode(_ data: [UInt8]) -> String {
    var output = String.UnicodeScalarView()
    var index = 0
    while index < data.count {
      let chunk = data[index..<min(index + 3, data.count)]
      output += encodedGroup(Array(chunk))
      index += 3
    }
    return String(output)
  }

  /// One group of one to three bytes as four characters, `=` standing in for the missing ones.
  private static func encodedGroup(_ bytes: [UInt8]) -> [Unicode.Scalar] {
    let first = UInt32(bytes[0]) << 16
    let second = bytes.count > 1 ? UInt32(bytes[1]) << 8 : 0
    let third = bytes.count > 2 ? UInt32(bytes[2]) : 0
    let buffer = first | second | third
    let characters = (0..<4).map { alphabet[Int(buffer >> (18 - 6 * $0) & 0x3F)] }
    return Array(characters.prefix(bytes.count + 1)) + Array(repeating: "=", count: 3 - bytes.count)
  }
}
