/// The groups of classes the line breaking rules name together.
extension LineBreakClass {
  /// BK, CR, LF, or NL: a class that ends a line.
  var isHardBreak: Bool {
    switch self {
    case .carriageReturn, .lineFeed, .mandatoryBreak, .nextLine: true
    default: false
    }
  }

  /// AL or HL.
  var isLetter: Bool {
    self == .alphabetic || self == .hebrewLetter
  }

  /// HY or HH.
  var isHyphen: Bool {
    self == .hyphen || self == .unambiguousHyphen
  }

  /// CL or CP.
  var isClosing: Bool {
    self == .closePunctuation || self == .closeParenthesis
  }

  /// PR or PO.
  var isNumericAffix: Bool {
    self == .prefixNumeric || self == .postfixNumeric
  }

  /// ID, EB, or EM.
  var isIdeographicLike: Bool {
    switch self {
    case .emojiBase, .emojiModifier, .ideographic: true
    default: false
    }
  }

  /// JL, JV, JT, H2, or H3: a piece of a Korean syllable block.
  var isHangul: Bool {
    switch self {
    case .hangulLV, .hangulLVT, .jamoLeading, .jamoTrailing, .jamoVowel: true
    default: false
    }
  }

  /// A class that a combining mark cannot attach to (rule LB9): the hard
  /// breaks, SP, and ZW.
  var rejectsCombiningMarks: Bool {
    isHardBreak || self == .space || self == .zeroWidthSpace
  }
}
