/// How a duration is written as a whole: Intl.DurationFormat's `style`
/// option, each raw value the option's.
public enum DurationFormatStyle: String, Hashable, Sendable, CaseIterable {
  /// Hours, minutes, and seconds as a clock, the rest short.
  case digital
  case long
  case narrow
  case short
}

/// How one unit of a duration is written: an option such as `hours`, each
/// raw value the option's, and `fractional` for a fraction of the unit
/// before it.
public enum DurationUnitStyle: String, Hashable, Sendable, CaseIterable {
  /// Digits after the decimal separator of the larger unit.
  case fractional
  case long
  case narrow
  /// Digits alone, as on a clock.
  case numeric
  case short
  /// Digits alone, at least two of them.
  case twoDigit = "2-digit"

  /// Whether the unit is written as digits alone.
  public var isNumeric: Bool { self == .numeric || self == .twoDigit }
}

/// Whether a unit of a duration is written when it is zero: an option such
/// as `hoursDisplay`, each raw value the option's.
public enum DurationUnitDisplay: String, Hashable, Sendable, CaseIterable {
  case always
  case auto
}
