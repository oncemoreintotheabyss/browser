import JSHeap

/// How `until` and `since` round their difference.
struct DifferenceSettings {
  var largestUnit: TemporalUnit
  var smallestUnit: TemporalUnit
  var increment: Int128
  var mode: RoundingMode
}

extension JSRuntime {
  /// GetDifferenceSettings for time units only, as Instant takes them.
  ///
  /// Temporal section 13.42: <https://tc39.es/proposal-temporal/#sec-temporal-getdifferencesettings>
  mutating func timeDifferenceSettings(
    _ options: JSObject?, isSince: Bool, defaultLargest: TemporalUnit
  )
    throws(JSThrow) -> DifferenceSettings
  {
    try differenceSettings(
      options, isSince: isSince, units: .hour ... .nanosecond, fallbackSmallest: .nanosecond,
      defaultLargest: defaultLargest)
  }

  /// GetDifferenceSettings: the largest and smallest units, both among
  /// `units`, the increment, and the rounding mode, negated for since.
  ///
  /// Temporal section 13.42: <https://tc39.es/proposal-temporal/#sec-temporal-getdifferencesettings>
  mutating func differenceSettings(
    _ options: JSObject?, isSince: Bool, units: ClosedRange<TemporalUnit>,
    fallbackSmallest: TemporalUnit, defaultLargest: TemporalUnit
  ) throws(JSThrow) -> DifferenceSettings {
    let largestChoice = try unitOption(options, "largestUnit")
    let increment = try roundingIncrement(options)
    let mode = try roundingMode(options, fallback: .trunc)
    let smallestChoice = try unitOption(options, "smallestUnit")
    if let unit = largestChoice?.unit, !units.contains(unit) {
      throw makeError(.rangeError, "largestUnit cannot be \(unit.name) here")
    }
    guard smallestChoice != .auto, smallestChoice?.unit.map(units.contains) != false else {
      throw makeError(.rangeError, "smallestUnit cannot be that here")
    }
    let smallest = smallestChoice?.unit ?? fallbackSmallest
    let largest = largestChoice?.unit ?? min(defaultLargest, smallest)
    if largest > smallest {
      throw makeError(.rangeError, "largestUnit must not be smaller than smallestUnit")
    }
    // MaximumTemporalDurationRoundingIncrement sets no maximum for a date
    // unit.
    if !smallest.isDateUnit {
      try validateIncrement(increment, smallest: smallest, largest: largest)
    }
    return DifferenceSettings(
      largestUnit: largest, smallestUnit: smallest, increment: increment,
      mode: isSince ? mode.negated : mode)
  }
}
