/// The Unicode Bidirectional Algorithm, UAX #9, for one paragraph: an
/// embedding level for every character.
///
/// The paragraph must not contain a paragraph separator (Bidi_Class B)
/// except as its last character; the caller splits on those. Levels here
/// are the ones rules P2 to I2 give. Rules L1 and L2 depend on where lines
/// break, and are ``BidiLineOrder``.
struct BidiParagraph {
  /// The Bidi_Class of each character, as the character database gives it.
  let classes: [BidiClass]

  /// The paragraph embedding level: 0 for left-to-right, 1 for
  /// right-to-left.
  let baseLevel: UInt8

  /// The resolved embedding level of each character. A character that rule
  /// X9 removes (see ``isRemoved``) has the level of the character before
  /// it.
  private(set) var levels: [UInt8]

  /// Whether rule X9 removes each character: embedding and override
  /// controls, PDF, and boundary neutrals. They take no part in ordering.
  var isRemoved: [Bool] {
    classes.map(\.isRemovedFromLevelRuns)
  }

  /// Resolves a paragraph.
  ///
  /// - Parameters:
  ///   - scalars: The paragraph's characters.
  ///   - baseDirection: The paragraph direction, or nil to take it from the
  ///     first strong character (rules P2 and P3), which is CSS's
  ///     `unicode-bidi: plaintext`.
  init(scalars: [Unicode.Scalar], baseDirection: TextDirection?) {
    classes = scalars.map(\.bidiClass)
    let pairs = BidiIsolatePairs(classes: classes)
    switch baseDirection {
    case .leftToRight: baseLevel = 0
    case .rightToLeft: baseLevel = 1
    case nil: baseLevel = pairs.firstStrongLevel(in: classes.indices, classes: classes) ?? 0
    }

    let explicit = BidiExplicitLevels(classes: classes, pairs: pairs, baseLevel: baseLevel)
    levels = explicit.levels
    var types = explicit.classes
    let builder = BidiRunSequenceBuilder(
      originalClasses: classes, levels: levels, pairs: pairs, baseLevel: baseLevel)
    for sequence in builder.sequences() {
      let resolved = Self.resolvedTypes(of: sequence, types: types, scalars: scalars)
      for (position, index) in sequence.indices.enumerated() {
        types[index] = resolved[position]
        levels[index] = Self.implicitLevel(sequence.level, type: resolved[position])
      }
    }
    for index in classes.indices where classes[index].isRemovedFromLevelRuns {
      levels[index] = index > 0 ? levels[index - 1] : baseLevel
    }
  }

  /// Rules W1 to N2 for one isolating run sequence.
  private static func resolvedTypes(
    of sequence: BidiRunSequence,
    types: [BidiClass],
    scalars: [Unicode.Scalar]
  ) -> [BidiClass] {
    let sequenceTypes = sequence.indices.map { types[$0] }
    let weak = BidiWeakRules(types: sequenceTypes, startDirection: sequence.startDirection)
    let sequenceScalars = sequence.indices.map { scalars[$0] }
    let pairs = BidiBracketPairFinder().pairs(scalars: sequenceScalars, types: weak.types)
    let neutral = BidiNeutralRules(
      types: weak.types,
      wasNonspacingMark: sequenceTypes.map { $0 == .nonspacingMark },
      pairs: pairs,
      sequence: sequence
    )
    return neutral.types
  }

  /// Rules I1 and I2: text that runs against its embedding level goes up
  /// one level, and numbers go up to the next even level.
  private static func implicitLevel(_ level: UInt8, type: BidiClass) -> UInt8 {
    let isEven = level.isMultiple(of: 2)
    switch type {
    case .arabicNumber, .europeanNumber: return isEven ? level + 2 : level + 1
    case .leftToRight: return isEven ? level : level + 1
    case .rightToLeft: return isEven ? level + 1 : level
    default: return level
    }
  }
}
