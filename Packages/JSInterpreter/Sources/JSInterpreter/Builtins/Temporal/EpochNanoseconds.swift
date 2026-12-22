import JSHeap
import JSNumerics

/// Exact times: nanoseconds since the epoch, as Int128 inside and as
/// BigInts to scripts.
enum EpochNanoseconds {
  /// nsMaxInstant: 10^8 days after the epoch; nsMinInstant is its
  /// negation.
  ///
  /// Temporal section 8.5.1: <https://tc39.es/proposal-temporal/#sec-temporal-isvalidepochnanoseconds>
  static let maximum: Int128 = 8_640_000_000_000_000_000_000

  /// IsValidEpochNanoseconds.
  static func isValid(_ nanoseconds: Int128) -> Bool {
    nanoseconds.magnitude <= maximum.magnitude
  }

  /// The BigInt's value, or nil when it is too large for any Instant to
  /// hold, so too large for an Int128.
  static func exactly(_ value: BigInteger) -> Int128? {
    guard value.magnitudeBitWidth < 100 else { return nil }
    return Int128(bigIntToString(value))
  }

  /// The BigInt value of `nanoseconds`.
  static func bigInteger(_ nanoseconds: Int128) -> BigInteger {
    stringToBigInt(Array(String(nanoseconds).utf16)) ?? .zero
  }
}
