/// The shortest digits that identify a positive finite Number in some radix:
/// the integers `s`, `k` and `n` of step 5 of Number::toString.
///
/// The value denoted is `0.d1 d2 ... dk × radix^pointPosition`.
///
/// ECMA-262 section 6.1.6.1.20: <https://tc39.es/ecma262/#sec-numeric-types-number-tostring>
struct ShortestDigits: Equatable, Sendable {
  /// The `k` digits of `s`, most significant first, as digit values (not
  /// characters). The first and last are never zero.
  var digits: [UInt8]

  /// `n`: how many of the digits lie before the radix point. Zero or negative
  /// when the value is below 1 and the digits are preceded by zeros; greater
  /// than `digits.count` when they are followed by zeros.
  var pointPosition: Int
}
