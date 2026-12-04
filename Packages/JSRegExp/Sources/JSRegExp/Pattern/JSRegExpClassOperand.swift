/// One operand of a character class: a ClassAtom or a range of two without `v`, a
/// ClassSetOperand or a ClassSetRange with it (22.2.1).
public indirect enum JSRegExpClassOperand: Sendable, Hashable {
  /// One character value.
  case character(UInt32)

  /// Every character value from the first to the second, inclusive (CharacterRange).
  case range(UInt32, UInt32)

  /// `\d`, `\p{...}`, and the other CharacterClassEscapes.
  case escape(JSRegExpClassEscape)

  /// `[...]` inside a class, only with `v`.
  case nestedClass(JSRegExpCharacterClass)

  /// `\q{...|...}`, only with `v`: each string as its characters. A string may be empty.
  case strings([[UInt32]])
}
