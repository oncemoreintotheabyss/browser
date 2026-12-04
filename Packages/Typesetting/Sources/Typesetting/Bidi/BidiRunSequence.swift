/// An isolating run sequence, definition BD13: the characters that the
/// weak and neutral rules treat as neighbors. It is a level run, joined to
/// the level run that continues it on the far side of each isolate.
struct BidiRunSequence {
  /// The indices of the sequence's characters in the paragraph, ascending.
  var indices: [Int]

  /// The embedding level every character of the sequence has.
  var level: UInt8

  /// sos: L or R, standing in for the text before the sequence.
  var startDirection: BidiClass

  /// eos: L or R, standing in for the text after the sequence.
  var endDirection: BidiClass

  /// L for an even level, R for an odd one: the embedding direction.
  var embeddingDirection: BidiClass {
    BidiClass.direction(ofLevel: level)
  }
}

/// Rules X9 and X10: finds the isolating run sequences of a paragraph.
struct BidiRunSequenceBuilder {
  let originalClasses: [BidiClass]
  let levels: [UInt8]
  let pairs: BidiIsolatePairs
  let baseLevel: UInt8

  /// The indices of the characters rule X9 keeps, ascending.
  private var retained: [Int] {
    originalClasses.indices.filter { !originalClasses[$0].isRemovedFromLevelRuns }
  }

  /// Every sequence, in order of its first character.
  func sequences() -> [BidiRunSequence] {
    let retained = retained
    let runs = levelRuns(of: retained)
    var runStartingAt: [Int: Int] = [:]
    for (number, run) in runs.enumerated() {
      runStartingAt[run[0]] = number
    }
    var positionOf: [Int: Int] = [:]
    for (position, index) in retained.enumerated() {
      positionOf[index] = position
    }

    var sequences: [BidiRunSequence] = []
    for run in runs where pairs.matchingInitiator[run[0]] == nil {
      var indices = run
      while let last = indices.last, let pop = pairs.matchingPop[last],
        let next = runStartingAt[pop]
      {
        indices += runs[next]
      }
      sequences.append(sequence(of: indices, retained: retained, positionOf: positionOf))
    }
    return sequences
  }

  /// Maximal stretches of kept characters that share a level: BD7.
  private func levelRuns(of retained: [Int]) -> [[Int]] {
    var runs: [[Int]] = []
    for index in retained {
      if let last = runs.last?.last, levels[last] == levels[index] {
        runs[runs.count - 1].append(index)
      } else {
        runs.append([index])
      }
    }
    return runs
  }

  /// Gives a sequence its level and its sos and eos: the direction of the
  /// higher of the levels on either side of each end.
  private func sequence(of indices: [Int], retained: [Int], positionOf: [Int: Int])
    -> BidiRunSequence
  {
    let first = indices[0]
    let last = indices[indices.count - 1]
    let level = levels[first]

    var levelBefore = baseLevel
    if let position = positionOf[first], position > 0 {
      levelBefore = levels[retained[position - 1]]
    }
    var levelAfter = baseLevel
    let endsWithUnmatchedIsolate =
      originalClasses[last].isIsolateInitiator && pairs.matchingPop[last] == nil
    if !endsWithUnmatchedIsolate, let position = positionOf[last], position + 1 < retained.count {
      levelAfter = levels[retained[position + 1]]
    }
    return BidiRunSequence(
      indices: indices,
      level: level,
      startDirection: BidiClass.direction(ofLevel: max(level, levelBefore)),
      endDirection: BidiClass.direction(ofLevel: max(level, levelAfter))
    )
  }
}
