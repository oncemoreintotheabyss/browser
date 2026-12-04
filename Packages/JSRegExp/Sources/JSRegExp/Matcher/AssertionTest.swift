/// CompileAssertion (22.2.2.4) for `^`, `$`, `\b`, and `\B`, with the flags in effect where the
/// assertion is.
enum AssertionTest: Sendable {
  /// `^`: at the start, or with `m` after a line terminator.
  case start(isMultiline: Bool)

  /// `$`: at the end, or with `m` before a line terminator.
  case end(isMultiline: Bool)

  /// `\b`, or `\B` when negated: IsWordChar on each side differs.
  case wordBoundary(isNegated: Bool, wordCharacters: CodePointSet)
}
