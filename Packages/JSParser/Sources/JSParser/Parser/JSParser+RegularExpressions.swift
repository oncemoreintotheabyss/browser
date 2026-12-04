import JSLexer
import JSRegExp

/// The seam for JSRegExp.
///
/// A regular expression literal's pattern and flags have early errors of their own
/// (IsValidRegularExpressionLiteral): the flags must be known and not repeated, `u` and `v` may not
/// be combined, and the pattern must parse under the grammar the flags select. JSRegExp checks
/// both.
extension JSParser {
  /// Checks `literal`'s flags and pattern.
  ///
  /// - Throws: a `JSSyntaxError` at the literal if JSRegExp rejects either.
  func validateRegularExpression(
    _ literal: JSRegularExpressionLiteral, at offset: Int
  ) throws(JSSyntaxError) {
    do {
      let flags = try JSRegExpFlags(source: literal.flags.utf16)
      _ = try JSRegExpPattern(source: literal.body.utf16, flags: flags)
    } catch {
      throw JSSyntaxError(message: error.message, utf8Offset: offset)
    }
  }
}
