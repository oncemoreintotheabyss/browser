import JSLexer

/// A binary operator and how tightly it binds.
struct JSBinaryOperation {
  enum Operator {
    case binary(JSBinaryOperator)
    case logical(JSLogicalOperator)
  }

  var `operator`: Operator

  /// Higher binds tighter. `**`, the one right-associative operator, is the highest.
  var precedence: Int

  static let relationalPrecedence = 8

  static let exponentiationPrecedence = 12

  init(_ binaryOperator: JSBinaryOperator, precedence: Int) {
    self.operator = .binary(binaryOperator)
    self.precedence = precedence
  }

  init(_ logicalOperator: JSLogicalOperator, precedence: Int) {
    self.operator = .logical(logicalOperator)
    self.precedence = precedence
  }
}

/// Which operator the current token is.
extension JSParser {
  /// The binary operator `token` is, if it is one here (`in` is not one where `[In]` is off).
  var binaryOperation: JSBinaryOperation? {
    switch token.kind {
    case .punctuator(let punctuator):
      return Self.binaryOperation(for: punctuator)
    case .identifierName:
      switch keyword {
      case .in where !context.contains(.disallowIn):
        return JSBinaryOperation(.isIn, precedence: JSBinaryOperation.relationalPrecedence)
      case .instanceof:
        return JSBinaryOperation(.instanceOf, precedence: JSBinaryOperation.relationalPrecedence)
      default:
        return nil
      }
    default:
      return nil
    }
  }

  private static func binaryOperation(for punctuator: JSPunctuator) -> JSBinaryOperation? {
    switch punctuator {
    case .nullishCoalescing: JSBinaryOperation(.nullishCoalescing, precedence: 1)
    case .logicalOr: JSBinaryOperation(.logicalOr, precedence: 2)
    case .logicalAnd: JSBinaryOperation(.logicalAnd, precedence: 3)
    case .bitwiseOr: JSBinaryOperation(.bitwiseOr, precedence: 4)
    case .bitwiseXor: JSBinaryOperation(.bitwiseXor, precedence: 5)
    case .bitwiseAnd: JSBinaryOperation(.bitwiseAnd, precedence: 6)
    case .equal: JSBinaryOperation(.equal, precedence: 7)
    case .notEqual: JSBinaryOperation(.notEqual, precedence: 7)
    case .strictEqual: JSBinaryOperation(.strictEqual, precedence: 7)
    case .strictNotEqual: JSBinaryOperation(.strictNotEqual, precedence: 7)
    case .lessThan: JSBinaryOperation(.lessThan, precedence: 8)
    case .lessThanOrEqual: JSBinaryOperation(.lessThanOrEqual, precedence: 8)
    case .greaterThan: JSBinaryOperation(.greaterThan, precedence: 8)
    case .greaterThanOrEqual: JSBinaryOperation(.greaterThanOrEqual, precedence: 8)
    case .leftShift: JSBinaryOperation(.leftShift, precedence: 9)
    case .signedRightShift: JSBinaryOperation(.signedRightShift, precedence: 9)
    case .unsignedRightShift: JSBinaryOperation(.unsignedRightShift, precedence: 9)
    case .plus: JSBinaryOperation(.add, precedence: 10)
    case .minus: JSBinaryOperation(.subtract, precedence: 10)
    case .multiply: JSBinaryOperation(.multiply, precedence: 11)
    case .divide: JSBinaryOperation(.divide, precedence: 11)
    case .remainder: JSBinaryOperation(.remainder, precedence: 11)
    case .exponentiate: JSBinaryOperation(.exponentiate, precedence: 12)
    default: nil
    }
  }

  var assignmentOperator: JSAssignmentOperator? {
    guard let punctuator else { return nil }
    return switch punctuator {
    case .assign: .assign
    case .plusAssign: .add
    case .minusAssign: .subtract
    case .multiplyAssign: .multiply
    case .divideAssign: .divide
    case .remainderAssign: .remainder
    case .exponentiateAssign: .exponentiate
    case .leftShiftAssign: .leftShift
    case .signedRightShiftAssign: .signedRightShift
    case .unsignedRightShiftAssign: .unsignedRightShift
    case .bitwiseAndAssign: .bitwiseAnd
    case .bitwiseOrAssign: .bitwiseOr
    case .bitwiseXorAssign: .bitwiseXor
    case .logicalAndAssign: .logicalAnd
    case .logicalOrAssign: .logicalOr
    case .nullishCoalescingAssign: .nullishCoalescing
    default: nil
    }
  }

  var unaryOperator: JSUnaryOperator? {
    switch token.kind {
    case .punctuator(.bitwiseNot): return .bitwiseNot
    case .punctuator(.logicalNot): return .logicalNot
    case .punctuator(.minus): return .minus
    case .punctuator(.plus): return .plus
    case .identifierName:
      switch keyword {
      case .delete: return .delete
      case .typeof: return .typeof
      case .void: return .void
      default: return nil
      }
    default: return nil
    }
  }

  var updateOperator: JSUpdateOperator? {
    switch punctuator {
    case .increment: .increment
    case .decrement: .decrement
    default: nil
    }
  }
}
