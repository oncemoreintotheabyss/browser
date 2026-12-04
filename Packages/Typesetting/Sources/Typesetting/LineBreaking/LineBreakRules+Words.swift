/// Rules LB26 to LB30b: Korean syllables, words, Brahmic syllables,
/// parentheses, flags, and emoji.
extension LineBreakRules {
  /// LB26 to LB30b, in order.
  func wordRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    let joins =
      isInsideKoreanSyllable(boundary) || isInsideWord(boundary)
      || isInsideBrahmicSyllable(boundary)
      || isBesideParenthesis(boundary) || isInsideFlag(boundary) || isInsideEmoji(boundary)
    return joins ? .prohibited : nil
  }

  /// LB26: `JL × (JL | JV | H2 | H3)`, `(JV | H2) × (JV | JT)`,
  /// `(JT | H3) × JT`
  /// LB27: `(JL | JV | JT | H2 | H3) × PO`, `PR × (JL | JV | JT | H2 | H3)`
  private func isInsideKoreanSyllable(_ boundary: Boundary) -> Bool {
    switch (boundary.before.breakClass, boundary.after.breakClass) {
    case (.jamoLeading, .hangulLV), (.jamoLeading, .hangulLVT), (.jamoLeading, .jamoLeading),
      (.jamoLeading, .jamoVowel):
      true
    case (.hangulLV, .jamoTrailing), (.hangulLV, .jamoVowel), (.jamoVowel, .jamoTrailing),
      (.jamoVowel, .jamoVowel):
      true
    case (.hangulLVT, .jamoTrailing), (.jamoTrailing, .jamoTrailing): true
    case (let before, .postfixNumeric): before.isHangul
    case (.prefixNumeric, let after): after.isHangul
    default: false
    }
  }

  /// LB28: `(AL | HL) × (AL | HL)`
  /// LB29: `IS × (AL | HL)`
  private func isInsideWord(_ boundary: Boundary) -> Bool {
    let before = boundary.before.breakClass
    return (before.isLetter || before == .infixNumeric) && boundary.after.breakClass.isLetter
  }

  /// LB28a: `AP × (AK | [◌] | AS)`, `(AK | [◌] | AS) × (VF | VI)`,
  /// `(AK | [◌] | AS) VI × (AK | [◌])`, `(AK | [◌] | AS) × (AK | [◌] | AS) VF`
  private func isInsideBrahmicSyllable(_ boundary: Boundary) -> Bool {
    let before = boundary.before
    let after = boundary.after
    if before.breakClass == .aksaraPrebase {
      return after.isAksaraBase
    }
    if before.breakClass == .virama {
      return after.isAksaraOrDottedCircle && (boundary.unit(at: -2)?.isAksaraBase ?? false)
    }
    guard before.isAksaraBase else { return false }

    let isBeforeVirama = after.breakClass == .viramaFinal || after.breakClass == .virama
    return isBeforeVirama || (after.isAksaraBase && boundary.breakClass(at: 1) == .viramaFinal)
  }

  /// LB30: `(AL | HL | NU) × [OP-$EastAsian]`,
  /// `[CP-$EastAsian] × (AL | HL | NU)`
  private func isBesideParenthesis(_ boundary: Boundary) -> Bool {
    let before = boundary.before
    let after = boundary.after
    let isWordBefore = before.breakClass.isLetter || before.breakClass == .numeric
    let isWordAfter = after.breakClass.isLetter || after.breakClass == .numeric
    let opens = isWordBefore && after.breakClass == .openPunctuation && !after.isEastAsian
    let closes = before.breakClass == .closeParenthesis && !before.isEastAsian && isWordAfter
    return opens || closes
  }

  /// LB30a: break between two regional indicators only when an even
  /// number of them come before: flags are pairs.
  private func isInsideFlag(_ boundary: Boundary) -> Bool {
    guard boundary.after.breakClass == .regionalIndicator else { return false }

    let indicatorsBefore = units[..<boundary.position].reversed().prefix {
      $0.breakClass == .regionalIndicator
    }
    return !indicatorsBefore.count.isMultiple(of: 2)
  }

  /// LB30b: `EB × EM`, `[\p{Extended_Pictographic}&\p{Cn}] × EM`
  private func isInsideEmoji(_ boundary: Boundary) -> Bool {
    let before = boundary.before
    return boundary.after.breakClass == .emojiModifier
      && (before.breakClass == .emojiBase || before.isUnassignedPictographic)
  }
}
