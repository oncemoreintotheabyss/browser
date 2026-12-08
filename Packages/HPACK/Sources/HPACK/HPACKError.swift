/// Why a header block could not be decoded. Each one is a connection error of type
/// COMPRESSION_ERROR in HTTP/2 (RFC 9113 section 4.3): the decoder's table may no longer
/// match the encoder's.
public enum HPACKError: Error, Sendable, Hashable {
  /// The block ended in the middle of a representation.
  case truncated
  /// An integer too large to be a length, an index, or a table size.
  case integerOverflow
  /// An index that is zero or beyond the static and dynamic tables.
  case invalidIndex(Int)
  /// A Huffman-coded string with the EOS symbol, or padding that is too long or not all ones.
  case invalidHuffmanCode
  /// A dynamic table size update larger than the limit the decoder allows.
  case tableSizeUpdateTooLarge(Int)
  /// A dynamic table size update after the first field of a block.
  case tableSizeUpdateNotAtStart
  /// The decoded header list is larger than the decoder allows.
  case headerListTooLarge
}
