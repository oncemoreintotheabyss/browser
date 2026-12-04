/// Rules N0 to N2: resolves bracket pairs and then every other neutral and
/// isolate formatting character of one isolating run sequence.
struct BidiNeutralRules {
  /// The types of the sequence's characters, in order.
  private(set) var types: [BidiClass]

  private let sequence: BidiRunSequence

  /// Which characters were nonspacing marks before rule W1.
  private let wasNonspacingMark: [Bool]

  init(
    types: [BidiClass], wasNonspacingMark: [Bool], pairs: [BidiBracketPair],
    sequence: BidiRunSequence
  ) {
    self.types = types
    self.wasNonspacingMark = wasNonspacingMark
    self.sequence = sequence
    for pair in pairs {
      resolve(pair)
    }
    resolveNeutrals()
  }

  /// N0: a bracket pair takes the embedding direction if it encloses any
  /// strong character of that direction. If it encloses only the opposite
  /// direction, it takes that direction when the text before it agrees,
  /// and the embedding direction when not. A pair around no strong
  /// character is left for N1 and N2.
  private mutating func resolve(_ pair: BidiBracketPair) {
    let embedding = sequence.embeddingDirection
    let enclosed = types[(pair.opening + 1)..<pair.closing].compactMap(\.strongDirectionForNeutrals)
    guard !enclosed.isEmpty else { return }

    if enclosed.contains(embedding) {
      setDirection(embedding, of: pair)
      return
    }
    let before = types[..<pair.opening].reversed().compactMap(\.strongDirectionForNeutrals).first
    let context = before ?? sequence.startDirection
    setDirection(context == embedding ? embedding : context, of: pair)
  }

  /// Sets both brackets, and the nonspacing marks that sat on them.
  private mutating func setDirection(_ direction: BidiClass, of pair: BidiBracketPair) {
    for bracket in [pair.opening, pair.closing] {
      types[bracket] = direction
      var mark = bracket + 1
      while mark < types.count, wasNonspacingMark[mark] {
        types[mark] = direction
        mark += 1
      }
    }
  }

  /// N1: neutrals between two strong characters of one direction take it.
  /// N2: the rest take the embedding direction.
  private mutating func resolveNeutrals() {
    var index = 0
    while index < types.count {
      guard types[index].isNeutralOrIsolate else {
        index += 1
        continue
      }
      var end = index
      while end < types.count, types[end].isNeutralOrIsolate {
        end += 1
      }
      let before = index > 0 ? types[index - 1].strongDirectionForNeutrals : sequence.startDirection
      let after = end < types.count ? types[end].strongDirectionForNeutrals : sequence.endDirection
      let direction = before == after ? before : nil
      let resolved = direction ?? sequence.embeddingDirection
      types.replaceSubrange(index..<end, with: repeatElement(resolved, count: end - index))
      index = end
    }
  }
}
