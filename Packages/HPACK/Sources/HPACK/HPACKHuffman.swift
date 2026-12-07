/// The static Huffman code of string literals (Appendix B), which QPACK uses too (RFC 9204
/// section 4.1.2): encoding, and decoding by walking a tree built once from the code.
///
/// https://www.rfc-editor.org/rfc/rfc7541#section-5.2
public enum HPACKHuffman {
  /// The number of octets `string` takes Huffman-coded, padding included.
  public static func encodedLength(of string: [UInt8]) -> Int {
    let bits = string.reduce(0) { $0 + codes[Int($1)].length }
    return (bits + 7) / 8
  }

  /// Appends `string` Huffman-coded, padded to an octet with the most significant bits of EOS
  /// (all ones).
  public static func encode(_ string: [UInt8], into output: inout [UInt8]) {
    var buffer: UInt64 = 0
    var bitCount = 0
    for octet in string {
      let code = codes[Int(octet)]
      buffer = buffer << code.length | UInt64(code.bits)
      bitCount += code.length
      while bitCount >= 8 {
        bitCount -= 8
        output.append(UInt8(truncatingIfNeeded: buffer >> bitCount))
      }
    }
    if bitCount > 0 {
      let padding = 8 - bitCount
      output.append(UInt8(truncatingIfNeeded: buffer << padding | (1 << padding - 1)))
    }
  }

  /// Decodes a Huffman-coded string. Fails on EOS, and on padding longer than seven bits or
  /// not all ones (section 5.2).
  public static func decode(_ octets: ArraySlice<UInt8>) throws(HPACKError) -> [UInt8] {
    let tree = Self.tree
    var output: [UInt8] = []
    var node = 0
    var bitsSinceSymbol = 0
    var isPaddingAllOnes = true
    for octet in octets {
      for shift in stride(from: 7, through: 0, by: -1) {
        let bit = Int(octet >> shift) & 1
        node = tree.children[node * 2 + bit]
        bitsSinceSymbol += 1
        isPaddingAllOnes = isPaddingAllOnes && bit == 1
        guard node > 0 else { throw .invalidHuffmanCode }
        let symbol = tree.symbols[node]
        guard symbol >= 0 else { continue }
        guard symbol < 256 else { throw .invalidHuffmanCode }
        output.append(UInt8(symbol))
        node = 0
        bitsSinceSymbol = 0
        isPaddingAllOnes = true
      }
    }
    guard bitsSinceSymbol <= 7, isPaddingAllOnes else { throw .invalidHuffmanCode }
    return output
  }

  static let tree = HPACKHuffmanTree(codes: codes)
}

/// The Huffman code as a binary tree in two flat arrays: node 0 is the root, node N's
/// children are at `children[2N]` (bit 0) and `children[2N + 1]` (bit 1), 0 meaning none, and
/// `symbols[N]` is the symbol of a leaf, -1 for an inner node.
struct HPACKHuffmanTree: Sendable {
  var children = [0, 0]
  var symbols = [-1]

  init(codes: [(bits: UInt32, length: Int)]) {
    for (symbol, code) in codes.enumerated() {
      var node = 0
      for shift in stride(from: code.length - 1, through: 0, by: -1) {
        let bit = Int(code.bits >> shift) & 1
        if children[node * 2 + bit] == 0 {
          children[node * 2 + bit] = symbols.count
          children += [0, 0]
          symbols.append(-1)
        }
        node = children[node * 2 + bit]
      }
      symbols[node] = symbol
    }
  }
}
