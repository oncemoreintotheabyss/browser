/// How a formatted number shows its magnitude: Intl.NumberFormat's
/// `notation` option, with `compactDisplay` for the compact notation.
public enum NumberNotation: Hashable, Sendable {
  /// A locale's abbreviation for the power of ten, such as `1.2K`.
  case compact(CompactDisplay)
  /// An exponent that is a multiple of three, such as `12.3E3`.
  case engineering
  /// One digit before the point and an exponent, such as `1.23E4`.
  case scientific
  case standard
}

/// How the compact notation writes the power of ten: Intl.NumberFormat's
/// `compactDisplay` option, each raw value the option's.
public enum CompactDisplay: String, Hashable, Sendable, CaseIterable {
  /// A word, such as `1.2 thousand`.
  case long
  /// An abbreviation, such as `1.2K`.
  case short
}
