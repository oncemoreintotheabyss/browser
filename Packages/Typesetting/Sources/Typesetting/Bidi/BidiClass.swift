/// The Bidi_Class of a character: the input to the Unicode Bidirectional
/// Algorithm, <https://www.unicode.org/reports/tr9/>. The comments give the
/// short names the algorithm's rules use.
enum BidiClass: UInt8, Sendable {
  /// AL
  case arabicLetter
  /// AN
  case arabicNumber
  /// BN
  case boundaryNeutral
  /// CS
  case commonSeparator
  /// EN
  case europeanNumber
  /// ES
  case europeanSeparator
  /// ET
  case europeanTerminator
  /// FSI
  case firstStrongIsolate
  /// L
  case leftToRight
  /// LRE
  case leftToRightEmbedding
  /// LRI
  case leftToRightIsolate
  /// LRO
  case leftToRightOverride
  /// NSM
  case nonspacingMark
  /// ON
  case otherNeutral
  /// B
  case paragraphSeparator
  /// PDF
  case popDirectionalFormat
  /// PDI
  case popDirectionalIsolate
  /// R
  case rightToLeft
  /// RLE
  case rightToLeftEmbedding
  /// RLI
  case rightToLeftIsolate
  /// RLO
  case rightToLeftOverride
  /// S
  case segmentSeparator
  /// WS
  case whiteSpace

  /// LRI, RLI, or FSI.
  var isIsolateInitiator: Bool {
    switch self {
    case .firstStrongIsolate, .leftToRightIsolate, .rightToLeftIsolate: true
    default: false
    }
  }

  /// The characters rule X9 removes: embedding and override initiators,
  /// PDF, and BN.
  var isRemovedFromLevelRuns: Bool {
    switch self {
    case .boundaryNeutral, .leftToRightEmbedding, .leftToRightOverride, .popDirectionalFormat,
      .rightToLeftEmbedding, .rightToLeftOverride:
      true
    default: false
    }
  }

  /// NI in the rules: B, S, WS, ON, and the isolate formatting characters.
  var isNeutralOrIsolate: Bool {
    switch self {
    case .otherNeutral, .paragraphSeparator, .popDirectionalIsolate, .segmentSeparator, .whiteSpace:
      true
    default: isIsolateInitiator
    }
  }

  /// What rule L1 resets when it trails a line or precedes a separator:
  /// whitespace, isolate formatting characters, and the characters X9
  /// removed.
  var isResetAtLineEnd: Bool {
    self == .whiteSpace || self == .popDirectionalIsolate || isIsolateInitiator
      || isRemovedFromLevelRuns
  }

  /// The direction this class counts as when the neutral rules look for
  /// strong context: L is L; R, EN, and AN are R; anything else is nothing.
  var strongDirectionForNeutrals: BidiClass? {
    switch self {
    case .leftToRight: .leftToRight
    case .arabicNumber, .europeanNumber, .rightToLeft: .rightToLeft
    default: nil
    }
  }

  /// L for an even embedding level, R for an odd one.
  static func direction(ofLevel level: UInt8) -> BidiClass {
    level.isMultiple(of: 2) ? .leftToRight : .rightToLeft
  }
}
