import JSLexer

/// The seam for JSRegExp.
///
/// A regular expression literal's pattern and flags have early errors of their own
/// (IsValidRegularExpressionLiteral): the flags must be known and not repeated, `u` and `v` may not
/// be combined, and the pattern must parse under the grammar the flags select. The flags are checked
/// here, since that needs no grammar. The pattern grammar belongs to the JSRegExp package, which
/// does not exist yet. Until it does, every pattern the lexer can delimit is accepted, and the
/// test262 tests that expect otherwise are on the expected-failures lists.
extension JSParser {
  private static let regularExpressionFlags: Set<Character> = [
    "d", "g", "i", "m", "s", "u", "v", "y",
  ]

  /// Checks `literal`'s flags. JSRegExp will validate its pattern here too.
  ///
  /// - Throws: a `JSSyntaxError` if a flag is unknown or repeated, or if `u` and `v` are both given.
  func validateRegularExpression(
    _ literal: JSRegularExpressionLiteral, at offset: Int
  ) throws(JSSyntaxError) {
    var seen: Set<Character> = []
    for flag in literal.flags {
      guard Self.regularExpressionFlags.contains(flag) else {
        throw JSSyntaxError(
          message: "Unknown regular expression flag '\(flag)'", utf8Offset: offset)
      }
      guard seen.insert(flag).inserted else {
        throw JSSyntaxError(
          message: "Repeated regular expression flag '\(flag)'", utf8Offset: offset)
      }
    }
    if seen.contains("u") && seen.contains("v") {
      throw JSSyntaxError(
        message: "A regular expression may not have both the 'u' and 'v' flags", utf8Offset: offset)
    }
  }
}
