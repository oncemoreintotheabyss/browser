/// A node of a parsed pattern (ECMA-262 22.2.1, with Annex B.1.2 for patterns without `u` or
/// `v`).
///
/// Characters are character values: code units in a pattern without `u` or `v`, code points in one
/// with either (22.2.2, "BMP pattern" and "Unicode pattern"). Escapes are already resolved, so
/// `\x41`, `A`, and `A` are the same node.
public indirect enum JSRegExpNode: Sendable, Hashable {
  /// Disjunction: two or more alternatives, tried in order.
  case disjunction([JSRegExpNode])

  /// Alternative: terms matched one after another. Never a single term, which stands alone.
  case alternative([JSRegExpNode])

  /// `^`, `$`, `\b`, or `\B`.
  case assertion(JSRegExpAssertion)

  /// `(?=`, `(?!`, `(?<=`, or `(?<!` around a disjunction.
  case lookaround(JSRegExpLookaround, JSRegExpNode)

  /// An atom (or, without `u` or `v`, a lookahead) and its quantifier.
  case quantified(JSRegExpNode, JSRegExpQuantifier)

  /// A single character: a PatternCharacter or a CharacterEscape.
  case character(UInt32)

  /// `.`.
  case dot

  /// `[...]` or `[^...]`.
  case characterClass(JSRegExpCharacterClass)

  /// `\d`, `\w`, `\p{...}`, and the others of CharacterClassEscape.
  case classEscape(JSRegExpClassEscape)

  /// `( Disjunction )` or `(?<name> Disjunction )`. Groups are numbered from 1 in the order of
  /// their opening parentheses.
  case capturingGroup(JSRegExpCapturingGroup)

  /// `(?: Disjunction )`, or `(?ims-ims: Disjunction )` with modifiers.
  case group(JSRegExpModifiers, JSRegExpNode)

  /// `\1` or `\k<name>`.
  case backreference(JSRegExpBackreference)
}
