/// A mathematical integer of any size: the value of a BigInt.
///
/// The operations are the BigInt type's own (ECMA-262 section 6.1.6.2), as
/// Swift operators and methods. Where the specification throws a RangeError
/// (a negative exponent, a result too large to make), the operation returns
/// `nil`; where it throws for division by zero, dividing by zero is a
/// precondition the caller checks first.
///
/// ECMA-262 section 6.1.6.2: <https://tc39.es/ecma262/#sec-ecmascript-language-types-bigint-type>
public struct BigInteger: Hashable, Sendable {
  /// Whether the value is below zero. Zero is never negative.
  public let isNegative: Bool

  /// The absolute value.
  let magnitude: BigNatural

  /// The largest result, in bits of its absolute value, that an operation
  /// makes. One that would be larger returns `nil` instead, the RangeError an
  /// implementation throws when it cannot make a BigInt.
  public static let maximumBitWidth = 1 << 20

  init(isNegative: Bool, magnitude: BigNatural) {
    self.isNegative = isNegative && !magnitude.isZero
    self.magnitude = magnitude
  }

  public init(_ value: Int) {
    self.init(isNegative: value < 0, magnitude: BigNatural(UInt64(value.magnitude)))
  }

  public static let zero = Self(0)

  public var isZero: Bool { magnitude.isZero }

  /// The number of bits in the binary representation of the absolute value:
  /// zero for zero.
  public var magnitudeBitWidth: Int { magnitude.bitWidth }

  /// The value as an `Int`, or `nil` when it does not fit one.
  public var intValue: Int? {
    guard magnitude.bitWidth <= 63 else { return nil }
    let limbs = magnitude.limbs(paddedTo: 2)
    let absolute = Int(limbs[0]) | Int(limbs[1]) << 32
    return isNegative ? -absolute : absolute
  }
}
