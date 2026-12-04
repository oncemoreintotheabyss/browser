/// A CharacterClass, or with `v` a NestedClass (22.2.2.8 CompileCharacterClass).
///
/// Without `v` the operation is always `.union`. With `v` a class is a ClassUnion, a
/// ClassIntersection, or a ClassSubtraction (22.2.1); an intersection or subtraction has two or
/// more operands, none of them a range.
public struct JSRegExpCharacterClass: Sendable, Hashable {
  /// `[^...]`.
  public var isNegated: Bool

  /// How the operands combine.
  public var operation: JSRegExpClassOperation

  /// The operands, in source order.
  public var operands: [JSRegExpClassOperand]

  public init(
    isNegated: Bool, operation: JSRegExpClassOperation = .union, operands: [JSRegExpClassOperand]
  ) {
    self.isNegated = isNegated
    self.operation = operation
    self.operands = operands
  }
}
