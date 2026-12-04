import JSLexer

/// The seam for JSRegExp.
///
/// A regular expression literal's pattern and flags have early errors of their own: the pattern must
/// parse under the grammar the flags select, and the flags must be known and not repeated. That
/// grammar belongs to the JSRegExp package, which does not exist yet. Until it does, every literal
/// the lexer can delimit is accepted here, and the test262 tests that expect otherwise are on the
/// expected-failures lists.
extension JSParser {
  /// Where JSRegExp will validate `literal`.
  ///
  /// - Throws: nothing yet.
  func validateRegularExpression(
    _ literal: JSRegularExpressionLiteral, at offset: Int
  ) throws(JSSyntaxError) {
  }
}
