import Foundation
import JSBytecode
import JSHeap
import JSNumerics

/// The numeric operators other than `+`, which ApplyStringOrNumericBinaryOperator
/// sends to the Number type's operations.
enum NumericOperator {
  case subtract, multiply, divide, remainder, exponentiate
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
      try checkStringLength(heap.length(of: leftString) + heap.length(of: rightString))
      return .string(
        heap.makeString(heap.codeUnits(of: leftString) + heap.codeUnits(of: rightString)))
    }
    let leftNumeric = try toNumeric(leftPrimitive)
    let rightNumeric = try toNumeric(rightPrimitive)
    if let leftNumber = leftNumeric.number, let rightNumber = rightNumeric.number {
      return .number(leftNumber + rightNumber)
    }
    guard let leftBigInt = leftNumeric.bigInt, let rightBigInt = rightNumeric.bigInt else {
      throw mixedNumericTypesError()
    }
    return .bigInt(heap.makeBigInt(heap.value(of: leftBigInt) + heap.value(of: rightBigInt)))
  }

  @inline(__always)
  mutating func subtract(_ left: JSValue, _ right: JSValue) throws(JSThrow) -> JSValue {
    if let left = left.number, let right = right.number { return .number(left - right) }
    return try applyNumeric(.subtract, left, right)
  }

  /// `++` and `--` after ToNumeric.
  @inline(__always)
  mutating func increment(_ value: JSValue, by step: Double) throws(JSThrow) -> JSValue {
    if let number = value.number { return .number(number + step) }
    return try incrementSlowly(value, by: step)
  }

  private mutating func incrementSlowly(_ value: JSValue, by step: Double) throws(JSThrow)
    -> JSValue
  {
    let numeric = try toNumeric(value)
    guard let bigInt = numeric.bigInt else { return .number(try toNumber(numeric) + step) }
    return .bigInt(heap.makeBigInt(heap.value(of: bigInt) + BigInteger(Int(step))))
  }

  mutating func arithmetic(
    _ operation: NumericOperator,
    _ destination: Register,
    _ left: Register,
    _ right: Register,
    _ state: ExecutionState
  ) throws(JSThrow) {
    set(destination, state, try applyNumeric(operation, value(left, state), value(right, state)))
  }

  /// The Number type's operations (6.1.6.1.4 to 6.1.6.1.19).
  static func apply(_ operation: NumericOperator, _ left: Double, _ right: Double) -> Double {
    switch operation {
    case .subtract: left - right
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
    if let leftBigInt = leftPrimitive.bigInt, let rightString = rightPrimitive.string {
      guard let rightValue = stringToBigInt(heap.codeUnits(of: rightString)) else { return nil }
      return heap.value(of: leftBigInt) < rightValue
    }
    if let leftString = leftPrimitive.string, let rightBigInt = rightPrimitive.bigInt {
      guard let leftValue = stringToBigInt(heap.codeUnits(of: leftString)) else { return nil }
      return leftValue < heap.value(of: rightBigInt)
    }
    return try isNumericLessThan(toNumeric(leftPrimitive), toNumeric(rightPrimitive))
  }

  /// IsLessThan's steps for two numeric values: Numbers, BigInts, or one
  /// of each.
  private func isNumericLessThan(_ left: JSValue, _ right: JSValue) -> Bool? {
    switch (left.bigInt, right.bigInt) {
    case (let leftBigInt?, let rightBigInt?):
      return heap.value(of: leftBigInt) < heap.value(of: rightBigInt)
    case (let leftBigInt?, nil):
      return compareBigIntToNumber(heap.value(of: leftBigInt), right.number ?? .nan)
        .map { $0 == .less }
    case (nil, let rightBigInt?):
      return compareBigIntToNumber(heap.value(of: rightBigInt), left.number ?? .nan)
        .map { $0 == .greater }
    case (nil, nil):
      let leftNumber = left.number ?? .nan
      let rightNumber = right.number ?? .nan
      if leftNumber.isNaN || rightNumber.isNaN { return nil }
      return leftNumber < rightNumber
    }
  }

  /// IsLooselyEqual ( x, y ): `==`.
  ///
  /// ECMA-262 section 7.2.14: <https://tc39.es/ecma262/#sec-islooselyequal>
  mutating func isLooselyEqual(_ left: JSValue, _ right: JSValue) throws(JSThrow) -> Bool {
    // An object with [[IsHTMLDDA]] equals null and undefined (B.3.6.2).
    if left.isNullish && heap.isHTMLDDA(right) || right.isNullish && heap.isHTMLDDA(left) {
      return true
    }
    if heap.typeOf(left) == heap.typeOf(right) || (left.isObject && right.isObject) {
      return heap.isStrictlyEqual(left, right)
    }
    if left.isNullish && right.isNullish { return true }
    if left.isNullish || right.isNullish { return false }
    if left.isNumber && right.isString || left.isString && right.isNumber {
      return try toNumber(left) == toNumber(right)
    }
    if let bigIntEquality = isLooselyEqualToBigInt(left, right) { return bigIntEquality }
    if left.isBoolean { return try isLooselyEqual(.number(toNumber(left)), right) }
    if right.isBoolean { return try isLooselyEqual(left, .number(toNumber(right))) }
    if right.isObject, !left.isObject { return try isLooselyEqual(left, toPrimitive(right)) }
    if left.isObject, !right.isObject { return try isLooselyEqual(toPrimitive(left), right) }
    return false
  }

  /// IsLooselyEqual's steps for a BigInt and a String or a Number, in
  /// either order; nil when neither side is a BigInt or the other side is
  /// neither. A Boolean or an object becomes a Number or a primitive first,
  /// and comes back here.
  private func isLooselyEqualToBigInt(_ left: JSValue, _ right: JSValue) -> Bool? {
    let bigInt: JSBigInt
    let other: JSValue
    if let leftBigInt = left.bigInt {
      (bigInt, other) = (leftBigInt, right)
    } else if let rightBigInt = right.bigInt {
      (bigInt, other) = (rightBigInt, left)
    } else {
      return nil
    }
    let value = heap.value(of: bigInt)
    if let string = other.string {
      return stringToBigInt(heap.codeUnits(of: string)) == value
    }
    if let number = other.number { return compareBigIntToNumber(value, number) == .equal }
    return nil
  }
}
