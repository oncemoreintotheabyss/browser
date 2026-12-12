/// How a BigInt's mathematical value compares to a Number's.
public enum NumericOrder: Sendable {
  case less
  case equal
  case greater
}

/// How the mathematical value of `bigInt` compares to that of `number`, or
/// `nil` when `number` is NaN. Exact, however large or fractional either is.
///
/// This is the step of IsLessThan and IsLooselyEqual that compares a BigInt
/// with a Number: ℝ(x) < ℝ(y) and ℝ(x) = ℝ(y), with the infinities on the
/// ends.
///
/// ECMA-262 section 7.2.13: <https://tc39.es/ecma262/#sec-islessthan>
public func compareBigIntToNumber(_ bigInt: BigInteger, _ number: Double) -> NumericOrder? {
  if number.isNaN { return nil }
  if number == .infinity { return .less }
  if number == -.infinity { return .greater }
  let floor = number.rounded(.down)
  guard let integerPart = numberToBigInt(floor) else { return nil }
  if bigInt < integerPart { return .less }
  if integerPart < bigInt { return .greater }
  // Equal to ⌊number⌋, which is below `number` when it has a fraction.
  return floor == number ? .equal : .less
}
