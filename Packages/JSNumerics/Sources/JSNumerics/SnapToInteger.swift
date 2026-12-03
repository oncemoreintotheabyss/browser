/// What SnapToInteger does with a finite Number that is not an integer.
public enum NonIntegerHandling: Sendable {
  /// It is out of range, as NaN and the infinities are.
  case reject
  /// Its fraction is dropped, rounding toward zero.
  case truncate
}

/// SnapToInteger ( arg, nonIntHandling [ , minimum [ , maximum ] ] ), for an
/// argument that is already a Number.
///
/// Returns the Number as an integer when it is finite, integral (or
/// truncated to be), and within the inclusive bounds given. Returns `nil`
/// where the specification throws a RangeError; throwing it is the caller's
/// job. This is how Number.prototype.toString reads its radix:
/// `snapToInteger(radix, .truncate, minimum: 2, maximum: 36)`.
///
/// The specification's bounds are optional. Here they are required, because
/// the result is an `Int` and an unbounded integral Number may not fit one.
///
/// ECMA-262 section 7.1.6: <https://tc39.es/ecma262/#sec-snaptointeger>
public func snapToInteger(
  _ number: Double,
  _ nonIntegerHandling: NonIntegerHandling,
  minimum: Int,
  maximum: Int
) -> Int? {
  guard number.isFinite else { return nil }
  var value = number
  if nonIntegerHandling == .truncate { value = number.rounded(.towardZero) }
  // `Int(exactly:)` is nil for a fraction and for what no Int holds, which is
  // out of any bounds an Int can express.
  guard let integer = Int(exactly: value), integer >= minimum, integer <= maximum else {
    return nil
  }
  return integer
}
