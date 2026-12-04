/// Rules LB20 to LB22: contingent breaks, hyphens, and ellipses.
extension LineBreakRules {
  /// LB20 to LB22, in order.
  func hyphenRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    let before = boundary.before.breakClass
    let after = boundary.after.breakClass
    // LB20: `÷ CB`, `CB ÷`
    if before == .contingentBreak || after == .contingentBreak {
      return .allowed
    }
    if isAfterWordInitialHyphen(boundary) {
      return .prohibited
    }
    return nonstarterRule(before: before, after: after) ?? hebrewRule(boundary)
  }

  /// LB20a: `(sot | BK | CR | LF | NL | SP | ZW | CB | GL) (HY | HH) × (AL | HL)`
  private func isAfterWordInitialHyphen(_ boundary: Boundary) -> Bool {
    guard boundary.before.breakClass.isHyphen, boundary.after.breakClass.isLetter else {
      return false
    }
    guard let preceding = boundary.breakClass(at: -2) else { return true }

    switch preceding {
    case .carriageReturn, .contingentBreak, .glue, .lineFeed, .mandatoryBreak, .nextLine, .space,
      .zeroWidthSpace:
      return true
    default: return false
    }
  }

  /// LB21: `× BA`, `× HH`, `× HY`, `× NS`, `BB ×`
  private func nonstarterRule(before: LineBreakClass, after: LineBreakClass)
    -> LineBreakOpportunity?
  {
    switch (before, after) {
    case (_, .breakAfter), (_, .hyphen), (_, .nonstarter), (_, .unambiguousHyphen): .prohibited
    case (.breakBefore, _): .prohibited
    default: nil
    }
  }

  /// LB21a: `HL (HY | HH) × [^HL]`
  /// LB21b: `SY × HL`
  /// LB22: `× IN`
  private func hebrewRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    let before = boundary.before.breakClass
    let after = boundary.after.breakClass
    if before.isHyphen, after != .hebrewLetter, boundary.breakClass(at: -2) == .hebrewLetter {
      return .prohibited
    }
    if before == .breakSymbols, after == .hebrewLetter {
      return .prohibited
    }
    return after == .inseparable ? .prohibited : nil
  }
}
