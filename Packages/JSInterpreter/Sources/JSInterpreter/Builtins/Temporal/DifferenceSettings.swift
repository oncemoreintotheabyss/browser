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
    let largestChoice = try unitOption(options, "largestUnit")
    let increment = try roundingIncrement(options)
    let mode = try roundingMode(options, fallback: .trunc)
    let smallestChoice = try unitOption(options, "smallestUnit")
    if let unit = largestChoice?.unit, unit.isDateUnit {
      throw makeError(.rangeError, "largestUnit must be a time unit")
    }
    guard smallestChoice != .auto, smallestChoice?.unit?.isDateUnit != true else {
      throw makeError(.rangeError, "smallestUnit must be a time unit")
    }
    let smallest = smallestChoice?.unit ?? .nanosecond
    let largest = largestChoice?.unit ?? min(defaultLargest, smallest)
    if largest > smallest {
      throw makeError(.rangeError, "largestUnit must not be smaller than smallestUnit")
    }
    try validateIncrement(increment, smallest: smallest, largest: largest)
    return DifferenceSettings(
      largestUnit: largest, smallestUnit: smallest, increment: increment,
      mode: isSince ? mode.negated : mode)
  }
}
