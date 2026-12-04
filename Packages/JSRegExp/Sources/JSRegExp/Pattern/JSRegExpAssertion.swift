/// A zero-width Assertion that looks at the characters next to the current position (22.2.2.4).
public enum JSRegExpAssertion: Sendable, Hashable {
  /// `^`: the start of the input, or of a line with `m`.
  case start
  /// `$`: the end of the input, or of a line with `m`.
  case end
  /// `\b`: between a word character and a character that is not one.
  case wordBoundary
  /// `\B`: anywhere `\b` does not match.
  case notWordBoundary
}
