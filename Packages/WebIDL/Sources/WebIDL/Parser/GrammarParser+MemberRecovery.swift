/// Recovery from a syntax error inside a member list.
extension GrammarParser {
  /// Members until the `}` that closes their definition. After a syntax error in one, records the
  /// error, skips to the end of that member, and goes on, so the definition keeps its other
  /// members and they are still validated.
  mutating func parseMembers(
    _ parseMember: (inout GrammarParser) throws(IDLSyntaxError) -> IDLMember
  ) -> [IDLMember] {
    var members: [IDLMember] = []
    while !at("}") && !isAtEnd {
      let start = position
      do throws(IDLSyntaxError) {
        members.append(try parseMember(&self))
      } catch {
        diagnostics.append(
          IDLDiagnostic(rule: "syntax", message: error.message, location: error.location))
        skipMember(from: start)
      }
    }
    return members
  }

  /// Skips from the start of a member with a syntax error to past the `;` that ends it, or to the
  /// `}` that closes the definition when that comes first: the first of either outside brackets.
  private mutating func skipMember(from start: Int) {
    var depth = 0
    var index = start
    while index < tokens.count - 1 {
      let token = tokens[index]
      if token.isSymbol("}") && depth == 0 { break }
      index += 1
      if token.isSymbol("{") || token.isSymbol("(") || token.isSymbol("[") {
        depth += 1
      } else if token.isSymbol("}") || token.isSymbol(")") || token.isSymbol("]") {
        depth = max(0, depth - 1)
      } else if token.isSymbol(";") && depth == 0 {
        break
      }
    }
    move(to: max(index, start + 1))
  }
}
