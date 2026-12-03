/// ToIntegerOrInfinity followed by ToFixedSizeInteger ( int, signed, bitWidth ),
/// for bit widths up to 32.
///
/// The signedness and bit width come from `Result`. Truncates toward zero and
/// wraps modulo 2^bitWidth; NaN and the infinities become 0.
///
/// ECMA-262 section 7.1.7: <https://tc39.es/ecma262/#sec-tofixedsizeinteger>
func toFixedSizeInteger<Result: FixedWidthInteger>(_ number: Double) -> Result {
  precondition(Result.bitWidth <= 32, "Only bit widths up to 32 are supported")
  guard number.isFinite else { return 0 }
  // The floating-point remainder is exact, has the sign of `number` and a
  // magnitude below 2^32, so it fits Int64. Truncating it gives an integer
  // congruent to truncate(number) modulo 2^32, and so modulo every smaller
  // power of two. Keeping the low bits is then the modulo of the spec, in
  // two's complement for signed results.
  let twoToThe32 = 4_294_967_296.0
  let remainder = number.truncatingRemainder(dividingBy: twoToThe32)
  return Result(truncatingIfNeeded: Int64(remainder))
}
