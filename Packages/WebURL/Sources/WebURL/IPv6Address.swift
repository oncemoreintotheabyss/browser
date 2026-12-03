extension WebURL {
  /// An IPv6 address: eight 16-bit pieces.
  /// https://url.spec.whatwg.org/#concept-ipv6
  public struct IPv6Address: Sendable, Hashable {
    /// The eight pieces, most significant first.
    public let pieces: [UInt16]

    /// Creates an address from exactly eight pieces; any other count is nil.
    public init?(pieces: [UInt16]) {
      guard pieces.count == 8 else { return nil }
      self.pieces = pieces
    }

    /// The compressed lowercase form without brackets, for example `::1`.
    /// https://url.spec.whatwg.org/#concept-ipv6-serializer
    public var serialized: String {
      var output = ""
      let compress = compressedPieceIndex
      var isIgnoringZeros = false
      for pieceIndex in pieces.indices {
        if isIgnoringZeros, pieces[pieceIndex] == 0 {
          continue
        }
        isIgnoringZeros = false
        if compress == pieceIndex {
          output += pieceIndex == 0 ? "::" : ":"
          isIgnoringZeros = true
          continue
        }
        output += String(pieces[pieceIndex], radix: 16)
        if pieceIndex != 7 {
          output += ":"
        }
      }
      return output
    }

    /// The index of the first piece in the longest run of two or more zero
    /// pieces, or nil when there is no such run.
    /// https://url.spec.whatwg.org/#find-the-ipv6-address-compressed-piece-index
    private var compressedPieceIndex: Int? {
      var longestIndex: Int?
      var longestSize = 1
      var foundIndex: Int?
      var foundSize = 0
      for pieceIndex in pieces.indices {
        if pieces[pieceIndex] != 0 {
          if foundSize > longestSize {
            longestIndex = foundIndex
            longestSize = foundSize
          }
          foundIndex = nil
          foundSize = 0
        } else {
          if foundIndex == nil {
            foundIndex = pieceIndex
          }
          foundSize += 1
        }
      }
      return foundSize > longestSize ? foundIndex : longestIndex
    }
  }
}
