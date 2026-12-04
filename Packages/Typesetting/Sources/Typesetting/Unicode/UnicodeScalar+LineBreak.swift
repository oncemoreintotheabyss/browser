import ICU

/// Line breaking character properties, read from the system's ICU.
extension Unicode.Scalar {
  /// The scalar's Line_Break class, as the character database gives it.
  var lineBreakClass: LineBreakClass {
    let value = u_getIntPropertyValue(UChar32(value), UCHAR_LINE_BREAK)
    return Self.lineBreakClasses[UInt32(value)] ?? .unknown
  }

  private static let lineBreakClasses = Dictionary(
    uniqueKeysWithValues: lineBreakClassPairs.map { ($0.0.rawValue, $0.1) })

  private static let lineBreakClassPairs: [(ULineBreak, LineBreakClass)] = [
    (U_LB_AKSARA, .aksara),
    (U_LB_AKSARA_PREBASE, .aksaraPrebase),
    (U_LB_AKSARA_START, .aksaraStart),
    (U_LB_ALPHABETIC, .alphabetic),
    (U_LB_AMBIGUOUS, .ambiguous),
    (U_LB_BREAK_AFTER, .breakAfter),
    (U_LB_BREAK_BEFORE, .breakBefore),
    (U_LB_BREAK_BOTH, .breakBoth),
    (U_LB_BREAK_SYMBOLS, .breakSymbols),
    (U_LB_CARRIAGE_RETURN, .carriageReturn),
    (U_LB_CLOSE_PARENTHESIS, .closeParenthesis),
    (U_LB_CLOSE_PUNCTUATION, .closePunctuation),
    (U_LB_COMBINING_MARK, .combiningMark),
    (U_LB_COMPLEX_CONTEXT, .complexContext),
    (U_LB_CONDITIONAL_JAPANESE_STARTER, .conditionalJapaneseStarter),
    (U_LB_CONTINGENT_BREAK, .contingentBreak),
    (U_LB_E_BASE, .emojiBase),
    (U_LB_E_MODIFIER, .emojiModifier),
    (U_LB_EXCLAMATION, .exclamation),
    (U_LB_GLUE, .glue),
    (U_LB_H2, .hangulLV),
    (U_LB_H3, .hangulLVT),
    (U_LB_HEBREW_LETTER, .hebrewLetter),
    (U_LB_HYPHEN, .hyphen),
    (U_LB_IDEOGRAPHIC, .ideographic),
    (U_LB_INFIX_NUMERIC, .infixNumeric),
    (U_LB_INSEPARABLE, .inseparable),
    (U_LB_JL, .jamoLeading),
    (U_LB_JT, .jamoTrailing),
    (U_LB_JV, .jamoVowel),
    (U_LB_LINE_FEED, .lineFeed),
    (U_LB_MANDATORY_BREAK, .mandatoryBreak),
    (U_LB_NEXT_LINE, .nextLine),
    (U_LB_NONSTARTER, .nonstarter),
    (U_LB_NUMERIC, .numeric),
    (U_LB_OPEN_PUNCTUATION, .openPunctuation),
    (U_LB_POSTFIX_NUMERIC, .postfixNumeric),
    (U_LB_PREFIX_NUMERIC, .prefixNumeric),
    (U_LB_QUOTATION, .quotation),
    (U_LB_REGIONAL_INDICATOR, .regionalIndicator),
    (U_LB_SPACE, .space),
    (U_LB_SURROGATE, .surrogate),
    (U_LB_UNAMBIGUOUS_HYPHEN, .unambiguousHyphen),
    (U_LB_UNKNOWN, .unknown),
    (U_LB_VIRAMA, .virama),
    (U_LB_VIRAMA_FINAL, .viramaFinal),
    (U_LB_WORD_JOINER, .wordJoiner),
    (U_LB_ZWJ, .zeroWidthJoiner),
    (U_LB_ZWSPACE, .zeroWidthSpace),
  ]

  /// The scalar's General_Category, as ICU numbers it.
  private var generalCategory: UCharCategory {
    UCharCategory(rawValue: UInt32(u_charType(UChar32(value))))
  }

  /// General_Category Mn or Mc.
  var isNonspacingOrSpacingMark: Bool {
    generalCategory == U_NON_SPACING_MARK || generalCategory == U_COMBINING_SPACING_MARK
  }

  /// General_Category Pi.
  var isInitialPunctuation: Bool {
    generalCategory == U_INITIAL_PUNCTUATION
  }

  /// General_Category Pf.
  var isFinalPunctuation: Bool {
    generalCategory == U_FINAL_PUNCTUATION
  }

  /// Extended_Pictographic and not yet assigned: a code point reserved for
  /// a future emoji.
  var isUnassignedPictographic: Bool {
    generalCategory == U_UNASSIGNED
      && u_hasBinaryProperty(UChar32(value), UCHAR_EXTENDED_PICTOGRAPHIC) != 0
  }

  /// East_Asian_Width Fullwidth, Wide, or Halfwidth: `$EastAsian` in the
  /// line breaking rules.
  var isEastAsian: Bool {
    let width = UEastAsianWidth(
      rawValue: UInt32(u_getIntPropertyValue(UChar32(value), UCHAR_EAST_ASIAN_WIDTH)))
    return width == U_EA_FULLWIDTH || width == U_EA_WIDE || width == U_EA_HALFWIDTH
  }
}
