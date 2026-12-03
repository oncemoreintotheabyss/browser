/// The numeric part of a `<number-token>`, `<percentage-token>`, or
/// `<dimension-token>`.
public struct CSSNumericValue: Sendable, Hashable {
  /// The sign character a number was written with.
  public enum Sign: Sendable, Hashable {
    case minus
    case plus
  }

  /// The number's value. The sign is already applied.
  public var value: Double

  /// The specification's type flag: `true` for "integer", `false` for
  /// "number". A number is an integer when it is written without a
  /// fractional part and without an exponent.
  public var isInteger: Bool

  /// The specification's sign character: the `+` or `-` the number was
  /// written with, or `nil` when it was written without one.
  public var sign: Sign?

  public init(value: Double, isInteger: Bool, sign: Sign? = nil) {
    self.value = value
    self.isInteger = isInteger
    self.sign = sign
  }
}
