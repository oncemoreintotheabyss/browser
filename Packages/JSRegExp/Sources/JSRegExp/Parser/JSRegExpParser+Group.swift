/// The group Atoms: `( Disjunction )`, `(?<name> Disjunction )`, and `(?ims-ims: Disjunction )`
/// (22.2.1), with their early errors (22.2.1.1). Lookarounds are Assertions, parsed by
/// `parseAssertion`.
extension JSRegExpParser {
  /// A group, at its `(`.
  mutating func parseGroup() throws(JSRegExpSyntaxError) -> JSRegExpNode {
    let start = position
    position += 1
    if consume("?") {
      if consume("<") {
        return try parseCapturingGroup(name: parseGroupName(), start: start)
      }
      return try parseModifiersGroup(start: start)
    }
    return try parseCapturingGroup(name: nil, start: start)
  }

  private mutating func parseCapturingGroup(
    name: String?, start: Int
  ) throws(JSRegExpSyntaxError) -> JSRegExpNode {
    captureCount += 1
    let index = captureCount
    if let name, !namedGroups.add(name: name, index: index, place: place) {
      throw error("Duplicate capture group name '\(name)'", at: start)
    }
    let body = try parseDisjunction()
    guard consume(")") else { throw error("Unterminated group", at: start) }
    return .capturingGroup(JSRegExpCapturingGroup(index: index, name: name, body: body))
  }

  /// `(?` RegularExpressionModifiers `:` or `(?` RegularExpressionModifiers `-`
  /// RegularExpressionModifiers `:`, after the `(?`. Empty modifiers make `(?:`.
  private mutating func parseModifiersGroup(start: Int) throws(JSRegExpSyntaxError)
    -> JSRegExpNode
  {
    let added = try parseModifierFlags()
    var removed: JSRegExpFlags = []
    if consume("-") {
      removed = try parseModifierFlags()
      if added.isEmpty && removed.isEmpty {
        throw error("A modifiers group must add or remove a flag", at: start)
      }
      if !added.isDisjoint(with: removed) {
        throw error("A modifiers group may not both add and remove a flag", at: start)
      }
    }
    guard consume(":") else { throw error("Invalid group", at: start) }
    let body = try parseDisjunction()
    guard consume(")") else { throw error("Unterminated group", at: start) }
    return .group(JSRegExpModifiers(added: added, removed: removed), body)
  }

  /// RegularExpressionModifiers: any of `i`, `m`, and `s`, each at most once.
  private mutating func parseModifierFlags() throws(JSRegExpSyntaxError) -> JSRegExpFlags {
    var flags: JSRegExpFlags = []
    while let flag = modifierFlag(peekASCII()) {
      guard !flags.contains(flag) else { throw error("Repeated modifier") }
      flags.insert(flag)
      position += 1
    }
    return flags
  }

  private func modifierFlag(_ character: Unicode.Scalar?) -> JSRegExpFlags? {
    switch character {
    case "i": .ignoreCase
    case "m": .multiline
    case "s": .dotAll
    default: nil
    }
  }
}
