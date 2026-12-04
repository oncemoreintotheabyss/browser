import Foundation
import JSBytecode
import JSHeap
import JSNumerics

/// The numeric operators other than `+`, which ApplyStringOrNumericBinaryOperator
/// sends to the Number type's operations.
enum NumericOperator {
  case multiply, divide, remainder, exponentiate
  case leftShift, signedRightShift, unsignedRightShift
  case bitwiseAnd, bitwiseOr, bitwiseXor
}

enum ComparisonOperator {
  case lessThanOrEqual, greaterThan, greaterThanOrEqual
}

/// Arithmetic, comparison, and equality (ECMA-262 sections 6.1.6.1, 7.2,
/// and 13.15.3).
extension JSRuntime {
  /// `+`: ApplyStringOrNumericBinaryOperator with a fast path for two
  /// Numbers.
  ///
  /// ECMA-262 section 13.15.3: <https://tc39.es/ecma262/#sec-applystringornumericbinaryoperator>
  @inline(__always)
  mutating func add(_ left: JSValue, _ right: JSValue) throws(JSThrow) -> JSValue {
    if let left = left.number, let right = right.number { return .number(left + right) }
    return try addSlowly(left, right)
  }

  private mutating func addSlowly(_ left: JSValue, _ right: JSValue) throws(JSThrow) -> JSValue {
    let leftPrimitive = try toPrimitive(left)
    let rightPrimitive = try toPrimitive(right)
    if leftPrimitive.isString || rightPrimitive.isString {
      let leftString = try toString(leftPrimitive)
      let rightString = try toString(rightPrimitive)
      if heap.length(of: rightString) == 0 { return .string(leftString) }
      if heap.length(of: leftString) == 0 { return .string(rightString) }
      return .string(
        heap.makeString(heap.codeUnits(of: leftString) + heap.codeUnits(of: rightString)))
    }
    return .number(try toNumber(leftPrimitive) + toNumber(rightPrimitive))
  }

  @inline(__always)
  mutating func subtract(_ left: JSValue, _ right: JSValue) throws(JSThrow) -> JSValue {
    if let left = left.number, let right = right.number { return .number(left - right) }
    let leftNumber = try toNumber(left)
    return .number(leftNumber - (try toNumber(right)))
  }

  /// `++` and `--` after ToNumeric.
  @inline(__always)
  mutating func increment(_ value: JSValue, by step: Double) throws(JSThrow) -> JSValue {
    .number(try toNumber(value) + step)
  }

  mutating func arithmetic(
    _ operation: NumericOperator,
    _ destination: Register,
    _ left: Register,
    _ right: Register,
    _ state: ExecutionState
  ) throws(JSThrow) {
    let leftNumber = try toNumber(value(left, state))
    let rightNumber = try toNumber(value(right, state))
    set(destination, state, .number(Self.apply(operation, leftNumber, rightNumber)))
  }

  /// The Number type's operations (6.1.6.1.4 to 6.1.6.1.19).
  static func apply(_ operation: NumericOperator, _ left: Double, _ right: Double) -> Double {
    switch operation {
    case .multiply: left * right
    case .divide: left / right
    case .remainder: left.truncatingRemainder(dividingBy: right)
    case .exponentiate: exponentiate(left, right)
    case .leftShift: Double(toInt32(left) << (toUInt32(right) & 31))
    case .signedRightShift: Double(toInt32(left) >> (toUInt32(right) & 31))
    case .unsignedRightShift: Double(toUInt32(left) >> (toUInt32(right) & 31))
    case .bitwiseAnd: Double(toInt32(left) & toInt32(right))
    case .bitwiseOr: Double(toInt32(left) | toInt32(right))
    case .bitwiseXor: Double(toInt32(left) ^ toInt32(right))
    }
  }

  /// Number::exponentiate, which differs from C's `pow` where the base's
  /// magnitude is 1 and the exponent is infinite or NaN.
  ///
  /// ECMA-262 section 6.1.6.1.3: <https://tc39.es/ecma262/#sec-numeric-types-number-exponentiate>
  static func exponentiate(_ base: Double, _ exponent: Double) -> Double {
    if exponent.isNaN { return .nan }
    if exponent == 0 { return 1 }
    if base.isNaN { return .nan }
    if abs(base) == 1, exponent.isInfinite { return .nan }
    return Foundation.pow(base, exponent)
  }

  @inline(__always)
  mutating func lessThan(_ left: JSValue, _ right: JSValue) throws(JSThrow) -> JSValue {
    if let left = left.number, let right = right.number { return .boolean(left < right) }
    return .boolean(try isLessThan(left, right, leftFirst: true) == true)
  }

  mutating func compare(_ left: JSValue, _ right: JSValue, _ operation: ComparisonOperator)
    throws(JSThrow) -> JSValue
  {
    switch operation {
    case .greaterThan: return .boolean(try isLessThan(right, left, leftFirst: false) == true)
    case .lessThanOrEqual:
      let result = try isLessThan(right, left, leftFirst: false)
      return .boolean(result == false)
    case .greaterThanOrEqual:
      let result = try isLessThan(left, right, leftFirst: true)
      return .boolean(result == false)
    }
  }

  /// IsLessThan ( x, y, LeftFirst ): true, false, or nil for undefined (a
  /// NaN was involved).
  ///
  /// ECMA-262 section 7.2.13: <https://tc39.es/ecma262/#sec-islessthan>
  mutating func isLessThan(_ left: JSValue, _ right: JSValue, leftFirst: Bool) throws(JSThrow)
    -> Bool?
  {
    let leftPrimitive: JSValue
    let rightPrimitive: JSValue
    if leftFirst {
      leftPrimitive = try toPrimitive(left, preferring: .number)
      rightPrimitive = try toPrimitive(right, preferring: .number)
    } else {
      rightPrimitive = try toPrimitive(right, preferring: .number)
      leftPrimitive = try toPrimitive(left, preferring: .number)
    }
    if let leftString = leftPrimitive.string, let rightString = rightPrimitive.string {
      return heap.codeUnits(of: leftString).lexicographicallyPrecedes(
        heap.codeUnits(of: rightString))
    }
    let leftNumber = try toNumber(leftPrimitive)
    let rightNumber = try toNumber(rightPrimitive)
    if leftNumber.isNaN || rightNumber.isNaN { return nil }
    return leftNumber < rightNumber
  }

  /// IsLooselyEqual ( x, y ): `==`.
  ///
  /// ECMA-262 section 7.2.14: <https://tc39.es/ecma262/#sec-islooselyequal>
  mutating func isLooselyEqual(_ left: JSValue, _ right: JSValue) throws(JSThrow) -> Bool {
    if heap.typeOf(left) == heap.typeOf(right) || (left.isObject && right.isObject) {
      return heap.isStrictlyEqual(left, right)
    }
    if left.isNullish && right.isNullish { return true }
    if left.isNullish || right.isNullish { return false }
    if left.isNumber && right.isString || left.isString && right.isNumber {
      return try toNumber(left) == toNumber(right)
    }
    if left.isBoolean { return try isLooselyEqual(.number(toNumber(left)), right) }
    if right.isBoolean { return try isLooselyEqual(left, .number(toNumber(right))) }
    if right.isObject, !left.isObject { return try isLooselyEqual(left, toPrimitive(right)) }
    if left.isObject, !right.isObject { return try isLooselyEqual(toPrimitive(left), right) }
    return false
  }
}
