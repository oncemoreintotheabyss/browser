/// HPACK's string literals: a flag for Huffman coding, the length in a 7-bit prefix, then the
/// octets.
///
/// https://www.rfc-editor.org/rfc/rfc7541#section-5.2
enum HPACKString {
  /// Appends `string`, Huffman-coded unless that is longer (as RFC 7541's own examples do
  /// when the two are the same length).
  static func encode(_ string: [UInt8], into output: inout [UInt8]) {
    let huffmanLength = HPACKHuffman.encodedLength(of: string)
    if huffmanLength <= string.count {
      HPACKInteger.encode(huffmanLength, prefixBits: 7, flags: 0x80, into: &output)
      HPACKHuffman.encode(string, into: &output)
    } else {
      HPACKInteger.encode(string.count, prefixBits: 7, flags: 0, into: &output)
      output += string
    }
  }

  /// Reads a string literal at `index`, moving past it.
  static func decode(_ bytes: [UInt8], at index: inout Int) throws(HPACKError) -> [UInt8] {
    guard index < bytes.count else { throw .truncated }
    let isHuffman = bytes[index] & 0x80 != 0
    let length = try HPACKInteger.decode(bytes, at: &index, prefixBits: 7)
    guard length <= bytes.count - index else { throw .truncated }
    let octets = bytes[index..<index + length]
    index += length
    return isHuffman ? try HPACKHuffman.decode(octets) : Array(octets)
  }
}
