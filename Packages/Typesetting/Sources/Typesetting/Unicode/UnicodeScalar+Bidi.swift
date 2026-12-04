import ICU

/// Bidirectional character properties, read from the system's ICU.
extension Unicode.Scalar {
  /// The scalar's Bidi_Class.
  var bidiClass: BidiClass {
    switch u_charDirection(UChar32(value)) {
    case U_ARABIC_NUMBER: .arabicNumber
    case U_BLOCK_SEPARATOR: .paragraphSeparator
    case U_BOUNDARY_NEUTRAL: .boundaryNeutral
    case U_COMMON_NUMBER_SEPARATOR: .commonSeparator
    case U_DIR_NON_SPACING_MARK: .nonspacingMark
    case U_EUROPEAN_NUMBER: .europeanNumber
    case U_EUROPEAN_NUMBER_SEPARATOR: .europeanSeparator
    case U_EUROPEAN_NUMBER_TERMINATOR: .europeanTerminator
    case U_FIRST_STRONG_ISOLATE: .firstStrongIsolate
    case U_LEFT_TO_RIGHT: .leftToRight
    case U_LEFT_TO_RIGHT_EMBEDDING: .leftToRightEmbedding
    case U_LEFT_TO_RIGHT_ISOLATE: .leftToRightIsolate
    case U_LEFT_TO_RIGHT_OVERRIDE: .leftToRightOverride
    case U_POP_DIRECTIONAL_FORMAT: .popDirectionalFormat
    case U_POP_DIRECTIONAL_ISOLATE: .popDirectionalIsolate
    case U_RIGHT_TO_LEFT: .rightToLeft
    case U_RIGHT_TO_LEFT_ARABIC: .arabicLetter
    case U_RIGHT_TO_LEFT_EMBEDDING: .rightToLeftEmbedding
    case U_RIGHT_TO_LEFT_ISOLATE: .rightToLeftIsolate
    case U_RIGHT_TO_LEFT_OVERRIDE: .rightToLeftOverride
    case U_SEGMENT_SEPARATOR: .segmentSeparator
    case U_WHITE_SPACE_NEUTRAL: .whiteSpace
    default: .otherNeutral
    }
  }

  /// Whether the scalar's Bidi_Paired_Bracket_Type is Open.
  var isOpeningBracket: Bool {
    u_getIntPropertyValue(UChar32(value), UCHAR_BIDI_PAIRED_BRACKET_TYPE)
      == Int32(U_BPT_OPEN.rawValue)
  }

  /// Whether the scalar's Bidi_Paired_Bracket_Type is Close.
  var isClosingBracket: Bool {
    u_getIntPropertyValue(UChar32(value), UCHAR_BIDI_PAIRED_BRACKET_TYPE)
      == Int32(U_BPT_CLOSE.rawValue)
  }

  /// The scalar's Bidi_Paired_Bracket: the other half of the pair.
  var pairedBracket: Unicode.Scalar {
    Unicode.Scalar(UInt32(u_getBidiPairedBracket(UChar32(value)))) ?? self
  }

  /// The scalar that stands for this bracket when pairs are matched. The
  /// angle brackets U+2329 and U+232A are canonically equivalent to U+3008
  /// and U+3009, and rule BD16 matches them as one pair.
  var canonicalBracket: Unicode.Scalar {
    switch value {
    case 0x2329: "\u{3008}"
    case 0x232A: "\u{3009}"
    default: self
    }
  }
}
