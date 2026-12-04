/// Rules LB23 to LB25: numbers and the letters, prefixes, and postfixes
/// around them.
extension LineBreakRules {
  /// LB23 to LB25, in order.
  func numberRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    alphanumericRule(boundary) ?? (isInsideNumber(boundary) ? .prohibited : nil)
  }

  /// LB23: `(AL | HL) × NU`, `NU × (AL | HL)`
  /// LB23a: `PR × (ID | EB | EM)`, `(ID | EB | EM) × PO`
  /// LB24: `(PR | PO) × (AL | HL)`, `(AL | HL) × (PR | PO)`
  private func alphanumericRule(_ boundary: Boundary) -> LineBreakOpportunity? {
    let before = boundary.before.breakClass
    let after = boundary.after.breakClass
    let joinsLetterAndDigit =
      (before.isLetter && after == .numeric) || (before == .numeric && after.isLetter)
    let joinsAffixAndIdeograph =
      (before == .prefixNumeric && after.isIdeographicLike)
      || (before.isIdeographicLike && after == .postfixNumeric)
    let joinsAffixAndLetter =
      (before.isNumericAffix && after.isLetter) || (before.isLetter && after.isNumericAffix)
    return joinsLetterAndDigit || joinsAffixAndIdeograph || joinsAffixAndLetter ? .prohibited : nil
  }

  /// LB25: do not break inside a number, written
  /// `(PR | PO)? (OP | HY)? IS? NU (NU | SY | IS)* (CL | CP)? (PR | PO)?`.
  private func isInsideNumber(_ boundary: Boundary) -> Bool {
    let before = boundary.before.breakClass
    switch boundary.after.breakClass {
    case .numeric:
      // `PO × NU`, `PR × NU`, `HY × NU`, `IS × NU`, `NU (SY | IS)* × NU`
      return before.isNumericAffix || before == .hyphen || before == .infixNumeric
        || endsNumber(at: boundary.position - 1, allowingClosing: false)
    case .openPunctuation:
      // `(PO | PR) × OP NU`, `(PO | PR) × OP IS NU`
      guard before.isNumericAffix else { return false }

      let following = boundary.breakClass(at: 1)
      return following == .numeric
        || (following == .infixNumeric && boundary.breakClass(at: 2) == .numeric)
    case .postfixNumeric, .prefixNumeric:
      // `NU (SY | IS)* (CL | CP)? × (PO | PR)`
      return endsNumber(at: boundary.position - 1, allowingClosing: true)
    default:
      return false
    }
  }

  /// Whether the units ending at `index` read `NU (SY | IS)*`, optionally
  /// followed by one CL or CP.
  private func endsNumber(at index: Int, allowingClosing: Bool) -> Bool {
    var index = index
    if allowingClosing, units[index].breakClass.isClosing {
      index -= 1
    }
    while index >= 0,
      units[index].breakClass == .breakSymbols || units[index].breakClass == .infixNumeric
    {
      index -= 1
    }
    return index >= 0 && units[index].breakClass == .numeric
  }
}
