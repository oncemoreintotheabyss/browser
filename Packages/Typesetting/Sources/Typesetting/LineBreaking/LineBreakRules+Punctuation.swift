/// Rules LB13 to LB19a: opening and closing punctuation, spaces, and
/// quotation marks.
extension LineBreakRules {
  /// LB13 to LB18, in order.
  func punctuationRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    closingRule(boundary)
      ?? openingRule(boundary)
      ?? finalQuotationRule(boundary)
      ?? infixRule(boundary)
      ?? afterSpacesRule(boundary)
  }

  /// LB13: `× CL`, `× CP`, `× EX`, `× SY`
  private func closingRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    switch boundary.after.breakClass {
    case .breakSymbols, .closeParenthesis, .closePunctuation, .exclamation: .prohibited
    default: nil
    }
  }

  /// LB14: `OP SP* ×`
  /// LB15a: `(sot | BK | CR | LF | NL | OP | QU | GL | SP | ZW) [\p{Pi}&QU] SP* ×`
  private func openingRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    guard let index = boundary.indexBeforeSpaces else { return nil }

    if units[index].breakClass == .openPunctuation {
      return .prohibited
    }
    guard units[index].isInitialQuotation else { return nil }
    guard index > 0 else { return .prohibited }

    switch units[index - 1].breakClass {
    case .carriageReturn, .glue, .lineFeed, .mandatoryBreak, .nextLine, .openPunctuation,
      .quotation, .space,
      .zeroWidthSpace:
      return .prohibited
    default: return nil
    }
  }

  /// LB15b: `× [\p{Pf}&QU] (SP | GL | WJ | CL | QU | CP | EX | IS | SY | BK
  /// | CR | LF | NL | ZW | eot)`
  private func finalQuotationRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    guard boundary.after.isFinalQuotation else { return nil }
    guard let following = boundary.breakClass(at: 1) else { return .prohibited }

    switch following {
    case .breakSymbols, .carriageReturn, .closeParenthesis, .closePunctuation, .exclamation, .glue,
      .infixNumeric, .lineFeed, .mandatoryBreak, .nextLine, .quotation, .space, .wordJoiner,
      .zeroWidthSpace:
      return .prohibited
    default: return nil
    }
  }

  /// LB15c: `SP ÷ IS NU`
  /// LB15d: `× IS`
  private func infixRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    guard boundary.after.breakClass == .infixNumeric else { return nil }

    let isDecimalAfterSpace =
      boundary.before.breakClass == .space && boundary.breakClass(at: 1) == .numeric
    return isDecimalAfterSpace ? .allowed : .prohibited
  }

  /// LB16: `(CL | CP) SP* × NS`
  /// LB17: `B2 SP* × B2`
  /// LB18: `SP ÷`
  private func afterSpacesRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    let after = boundary.after.breakClass
    if let index = boundary.indexBeforeSpaces {
      let base = units[index].breakClass
      if base.isClosing, after == .nonstarter {
        return .prohibited
      }
      if base == .breakBoth, after == .breakBoth {
        return .prohibited
      }
    }
    return boundary.before.breakClass == .space ? .allowed : nil
  }

  /// LB19: `× [QU - \p{Pi}]`, `[QU - \p{Pf}] ×`
  /// LB19a: `[^$EastAsian] × QU`, `× QU ([^$EastAsian] | eot)`,
  /// `QU × [^$EastAsian]`, `(sot | [^$EastAsian]) QU ×`
  func quotationRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    let before = boundary.before
    let after = boundary.after
    if after.breakClass == .quotation {
      let isBetweenEastAsian = before.isEastAsian && (boundary.unit(at: 1)?.isEastAsian ?? false)
      if !after.isInitialQuotation || !isBetweenEastAsian {
        return .prohibited
      }
    }
    if before.breakClass == .quotation {
      let isBetweenEastAsian = after.isEastAsian && (boundary.unit(at: -2)?.isEastAsian ?? false)
      if !before.isFinalQuotation || !isBetweenEastAsian {
        return .prohibited
      }
    }
    return nil
  }
}
