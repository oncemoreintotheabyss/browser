/// The operator of a `unaryExpression`.
public enum JSUnaryOperator: String, Sendable, CaseIterable {
  case bitwiseNot = "~"
  case delete
  case logicalNot = "!"
  case minus = "-"
  case plus = "+"
  case typeof
  case void
}

/// The operator of an `updateExpression`.
public enum JSUpdateOperator: String, Sendable, CaseIterable {
  case decrement = "--"
  case increment = "++"
}

/// The operator of a `binaryExpression`.
public enum JSBinaryOperator: String, Sendable, CaseIterable {
  case add = "+"
  case bitwiseAnd = "&"
  case bitwiseOr = "|"
  case bitwiseXor = "^"
  case divide = "/"
  case equal = "=="
  case exponentiate = "**"
  case greaterThan = ">"
  case greaterThanOrEqual = ">="
  case instanceOf = "instanceof"
  case isIn = "in"
  case leftShift = "<<"
  case lessThan = "<"
  case lessThanOrEqual = "<="
  case multiply = "*"
  case notEqual = "!="
  case remainder = "%"
  case signedRightShift = ">>"
  case strictEqual = "==="
  case strictNotEqual = "!=="
  case subtract = "-"
  case unsignedRightShift = ">>>"
}

/// The operator of a `logicalExpression`: the binary operators that short-circuit.
public enum JSLogicalOperator: String, Sendable, CaseIterable {
  case logicalAnd = "&&"
  case logicalOr = "||"
  case nullishCoalescing = "??"
}

/// The operator of an `assignmentExpression`.
public enum JSAssignmentOperator: String, Sendable, CaseIterable {
  case add = "+="
  case assign = "="
  case bitwiseAnd = "&="
  case bitwiseOr = "|="
  case bitwiseXor = "^="
  case divide = "/="
  case exponentiate = "**="
  case leftShift = "<<="
  case logicalAnd = "&&="
  case logicalOr = "||="
  case multiply = "*="
  case nullishCoalescing = "??="
  case remainder = "%="
  case signedRightShift = ">>="
  case subtract = "-="
  case unsignedRightShift = ">>>="

  /// Whether the right-hand side is evaluated only if the left-hand side's value asks for it.
  public var isLogical: Bool {
    self == .logicalAnd || self == .logicalOr || self == .nullishCoalescing
  }
}
