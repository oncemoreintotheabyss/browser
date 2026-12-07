import HPACK

/// QPACK's integers and string literals (RFC 9204 section 4.1): HPACK's, with a string's
/// Huffman flag just above a length prefix of any width.
///
/// https://www.rfc-editor.org/rfc/rfc9204#section-4.1
enum QPACKPrimitives {
  /// Reads an integer with an N-bit prefix, or nil when the bytes end first.
  static func integer(_ bytes: [UInt8], at index: inout Int, prefixBits: Int) throws(QPACKFailure)
    -> Int
  {
    do {
      return try HPACKInteger.decode(bytes, at: &index, prefixBits: prefixBits)
    } catch .truncated {
      throw .truncated
    } catch {
      throw .invalid("an integer too large")
    }
  }

  /// Reads a string literal whose length has an N-bit prefix, its Huffman flag the bit above.
  static func string(_ bytes: [UInt8], at index: inout Int, prefixBits: Int) throws(QPACKFailure)
    -> [UInt8]
  {
    guard index < bytes.count else { throw .truncated }
    let isHuffman = bytes[index] & (1 << prefixBits) != 0
    let length = try integer(bytes, at: &index, prefixBits: prefixBits)
    guard length <= bytes.count - index else { throw .truncated }
    let octets = bytes[index..<index + length]
    index += length
    guard isHuffman else { return Array(octets) }
    do {
      return try HPACKHuffman.decode(octets)
    } catch {
      throw .invalid("a Huffman-coded string that does not decode")
    }
  }

  /// Appends a string literal with an N-bit length prefix, the other bits of its first octet
  /// set to `flags`, Huffman-coded unless that is longer.
  static func appendString(
    _ string: [UInt8], prefixBits: Int, flags: UInt8, to output: inout [UInt8]
  ) {
    let huffmanLength = HPACKHuffman.encodedLength(of: string)
    if huffmanLength <= string.count {
      HPACKInteger.encode(
        huffmanLength, prefixBits: prefixBits, flags: flags | 1 << prefixBits, into: &output)
      HPACKHuffman.encode(string, into: &output)
    } else {
      HPACKInteger.encode(string.count, prefixBits: prefixBits, flags: flags, into: &output)
      output += string
    }
  }
}

/// A failure while reading: the bytes ended (more may come on a stream) or they are wrong.
enum QPACKFailure: Error {
  case truncated
  case invalid(String)
}
