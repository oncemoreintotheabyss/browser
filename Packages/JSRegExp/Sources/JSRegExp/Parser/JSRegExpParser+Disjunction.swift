/// Disjunction, Alternative, and Term (22.2.1; B.1.2 for Term without [UnicodeMode]).
extension JSRegExpParser {
  /// Disjunction: alternatives separated by `|`, up to a `)` or the end.
  mutating func parseDisjunction() throws(JSRegExpSyntaxError) -> JSRegExpNode {
    let disjunction = disjunctionCount
    disjunctionCount += 1
    var alternatives: [JSRegExpNode] = []
    repeat {
      place.append(NamedGroupTable.Step(disjunction: disjunction, alternative: alternatives.count))
      let alternative = try parseAlternative()
      place.removeLast()
      alternatives.append(alternative)
    } while consume("|")
    return alternatives.count == 1 ? alternatives[0] : .disjunction(alternatives)
  }

  /// Alternative: terms up to a `|`, a `)`, or the end.
  private mutating func parseAlternative() throws(JSRegExpSyntaxError) -> JSRegExpNode {
    var terms: [JSRegExpNode] = []
    while position < characters.count, !next(is: "|"), !next(is: ")") {
      terms.append(try parseTerm())
    }
    return terms.count == 1 ? terms[0] : .alternative(terms)
  }

  /// Term: an Assertion, or an Atom with an optional Quantifier. Without [UnicodeMode] a
  /// lookahead may be quantified too (QuantifiableAssertion).
  private mutating func parseTerm() throws(JSRegExpSyntaxError) -> JSRegExpNode {
    if let (assertion, isQuantifiable) = try parseAssertion() {
      guard isQuantifiable, let quantifier = try parseQuantifier() else { return assertion }
      return .quantified(assertion, quantifier)
    }
    let atom = try parseAtom()
    guard let quantifier = try parseQuantifier() else { return atom }
    return .quantified(atom, quantifier)
  }

  /// Assertion, and whether a Quantifier may follow it.
  private mutating func parseAssertion() throws(JSRegExpSyntaxError) -> (JSRegExpNode, Bool)? {
    if consume("^") { return (.assertion(.start), false) }
    if consume("$") { return (.assertion(.end), false) }
    if consume(spelling: "\\b") { return (.assertion(.wordBoundary), false) }
    if consume(spelling: "\\B") { return (.assertion(.notWordBoundary), false) }
    guard let lookaround = consumeLookaroundOpening() else { return nil }
    let body = try parseDisjunction()
    guard consume(")") else { throw error("Unterminated group") }
    return (.lookaround(lookaround, body), !isUnicodeMode && !lookaround.isBackward)
  }

  private mutating func consumeLookaroundOpening() -> JSRegExpLookaround? {
    if consume(spelling: "(?=") { return .lookahead }
    if consume(spelling: "(?!") { return .negativeLookahead }
    if consume(spelling: "(?<=") { return .lookbehind }
    if consume(spelling: "(?<!") { return .negativeLookbehind }
    return nil
  }
}
