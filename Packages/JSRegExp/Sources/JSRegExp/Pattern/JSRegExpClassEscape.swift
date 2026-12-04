/// A CharacterClassEscape (22.2.2.9 CompileToCharSet).
public enum JSRegExpClassEscape: Sendable, Hashable {
  /// `\d`
  case digit
  /// `\D`
  case notDigit
  /// `\s`
  case whiteSpace
  /// `\S`
  case notWhiteSpace
  /// `\w`
  case word
  /// `\W`
  case notWord
  /// `\p{...}`
  case property(JSRegExpProperty)
  /// `\P{...}`. Never a property of strings, which cannot be negated.
  case notProperty(JSRegExpProperty)
}
