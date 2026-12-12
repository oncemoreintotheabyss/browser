import JSHeap
import JSNumerics

/// The BigInt type's operations, and the steps of the operators that choose
/// between them and the Number type's (ECMA-262 sections 6.1.6.2 and
/// 13.15.3).
extension JSRuntime {
  /// ToNumeric ( value ): a Number, or a BigInt as it is.
  ///
  /// ECMA-262 section 7.1.3: <https://tc39.es/ecma262/#sec-tonumeric>
  mutating func toNumeric(_ value: JSValue) throws(JSThrow) -> JSValue {
    if value.isNumber || value.isBigInt { return value }
    let primitive = try toPrimitive(value, preferring: .number)
    if primitive.isBigInt { return primitive }
    return .number(try toNumber(primitive))
  }

  /// ApplyStringOrNumericBinaryOperator's steps after the string case: the
  /// Number operation for two Numbers, the BigInt one for two BigInts, and a
  /// TypeError for one of each.
  ///
  /// ECMA-262 section 13.15.3: <https://tc39.es/ecma262/#sec-applystringornumericbinaryoperator>
  mutating func applyNumeric(_ operation: NumericOperator, _ left: JSValue, _ right: JSValue)
    throws(JSThrow) -> JSValue
  {
    let leftNumeric = try toNumeric(left)
    let rightNumeric = try toNumeric(right)
    if let leftNumber = leftNumeric.number, let rightNumber = rightNumeric.number {
      return .number(Self.apply(operation, leftNumber, rightNumber))
    }
    guard let leftBigInt = leftNumeric.bigInt, let rightBigInt = rightNumeric.bigInt else {
      throw mixedNumericTypesError()
    }
    let result = try apply(operation, heap.value(of: leftBigInt), heap.value(of: rightBigInt))
    return .bigInt(heap.makeBigInt(result))
  }

  mutating func mixedNumericTypesError() -> JSThrow {
    makeError(.typeError, "Cannot mix BigInt and other types, use explicit conversions")
  }

  /// The BigInt type's binary operations (6.1.6.2.3 to 6.1.6.2.20).
  mutating func apply(_ operation: NumericOperator, _ left: BigInteger, _ right: BigInteger)
    throws(JSThrow) -> BigInteger
  {
    switch operation {
    case .subtract: return left - right
    case .multiply: return try withinLimit(left.multiplied(by: right))
    case .divide, .remainder:
      if right.isZero { throw makeError(.rangeError, "Division by zero") }
      let (quotient, remainder) = left.quotientAndRemainder(dividingBy: right)
      return operation == .divide ? quotient : remainder
    case .exponentiate:
      if right.isNegative { throw makeError(.rangeError, "Exponent must be non-negative") }
      return try withinLimit(left.raised(to: right))
    case .leftShift: return try withinLimit(left.shiftedLeft(by: right))
    case .signedRightShift: return try withinLimit(left.shiftedRight(by: right))
    case .unsignedRightShift:
      throw makeError(.typeError, "BigInts have no unsigned right shift, use >> instead")
    case .bitwiseAnd: return left & right
    case .bitwiseOr: return left | right
    case .bitwiseXor: return left ^ right
    }
  }

  /// A result, or the RangeError of a BigInt too large to make.
  mutating func withinLimit(_ result: BigInteger?) throws(JSThrow) -> BigInteger {
    guard let result else { throw makeError(.rangeError, "Maximum BigInt size exceeded") }
    return result
  }

  /// The unary operators on a value after ToNumeric: `-`, `~`, and the
  /// step of `++` and `--`.
  mutating func negate(_ value: JSValue) throws(JSThrow) -> JSValue {
    let numeric = try toNumeric(value)
    guard let bigInt = numeric.bigInt else { return .number(-(try toNumber(numeric))) }
    return .bigInt(heap.makeBigInt(-heap.value(of: bigInt)))
  }

  mutating func bitwiseNot(_ value: JSValue) throws(JSThrow) -> JSValue {
    let numeric = try toNumeric(value)
    guard let bigInt = numeric.bigInt else {
      return .number(Double(~toInt32(try toNumber(numeric))))
    }
    return .bigInt(heap.makeBigInt(~heap.value(of: bigInt)))
  }
}
