/// A bracket pair of one isolating run sequence: positions in the sequence
/// of an opening bracket and the closing bracket that matches it.
struct BidiBracketPair {
  var opening: Int
  var closing: Int
}

/// Definition BD16: finds the bracket pairs of one isolating run sequence.
struct BidiBracketPairFinder {
  /// An opening bracket waiting for its closing bracket.
  private struct Open {
    var closingBracket: Unicode.Scalar
    var position: Int
  }

  /// BD16 gives up on a sequence that nests brackets deeper than this.
  static let maximumDepth = 63

  /// The pairs, ordered by the position of the opening bracket.
  ///
  /// - Parameters:
  ///   - scalars: The sequence's characters.
  ///   - types: Their types after the weak rules. Only a bracket that is
  ///     still ON counts.
  func pairs(scalars: [Unicode.Scalar], types: [BidiClass]) -> [BidiBracketPair] {
    var open: [Open] = []
    var pairs: [BidiBracketPair] = []
    for (position, scalar) in scalars.enumerated() where types[position] == .otherNeutral {
      if scalar.isOpeningBracket {
        guard open.count < Self.maximumDepth else { break }

        open.append(Open(closingBracket: scalar.pairedBracket.canonicalBracket, position: position))
      } else if scalar.isClosingBracket {
        let bracket = scalar.canonicalBracket
        guard let match = open.lastIndex(where: { $0.closingBracket == bracket }) else { continue }

        pairs.append(BidiBracketPair(opening: open[match].position, closing: position))
        open.removeSubrange(match...)
      }
    }
    return pairs.sorted { $0.opening < $1.opening }
  }
}
