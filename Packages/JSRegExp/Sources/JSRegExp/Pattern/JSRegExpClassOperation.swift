/// How the operands of a character class combine (22.2.2.9 CompileToCharSet).
public enum JSRegExpClassOperation: Sendable, Hashable {
  /// Every operand's characters: ClassContents without `v`, ClassUnion with it.
  case union
  /// `&&`: the characters every operand has (ClassIntersection).
  case intersection
  /// `--`: the first operand's characters that no other operand has (ClassSubtraction).
  case subtraction
}
