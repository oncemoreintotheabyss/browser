import JSHeap

/// Temporal.Duration.prototype.round: relative to a plain date or a
/// ZonedDateTime, or with days of 24 hours.
extension JSRuntime {
  /// Temporal.Duration.prototype.round ( roundTo ).
  ///
  /// Temporal section 7.3.20: <https://tc39.es/proposal-temporal/#sec-temporal.duration.prototype.round>
  static func durationRound(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let record = try runtime.thisDuration(call, "round")
    let options = try runtime.unitOptions(runtime.argument(call, 0), shorthand: "smallestUnit")
    let largestUnit = try runtime.unitOption(options, "largestUnit")
    let relativeTo = try runtime.relativeToOption(options)
    let increment = try runtime.roundingIncrement(options)
    let mode = try runtime.roundingMode(options, fallback: .halfExpand)
    let smallestChoice = try runtime.unitOption(options, "smallestUnit")
    guard smallestChoice != .auto else {
      throw runtime.makeError(.rangeError, "smallestUnit cannot be auto")
    }
    if smallestChoice == nil && largestUnit == nil {
      throw runtime.makeError(.rangeError, "round needs a smallestUnit or a largestUnit")
    }
    let smallest = smallestChoice.flatMap(\.unit) ?? .nanosecond
    let existing = record.defaultLargestUnit
    let largest = largestUnit.flatMap(\.unit) ?? min(existing, smallest)
    if largest > smallest {
      throw runtime.makeError(.rangeError, "largestUnit must not be smaller than smallestUnit")
    }
    try runtime.validateIncrement(increment, smallest: smallest, largest: largest)
    let settings = DifferenceSettings(
      largestUnit: largest, smallestUnit: smallest, increment: increment, mode: mode)
    switch relativeTo {
    case .zoned(let zoned):
      let target = try runtime.addZoned(zoned, record.internalDuration, isConstrained: true)
      let rounded = try runtime.differenceZonedWithRounding(
        zoned, to: target, settings: settings)
      let result = rounded.date.record.withTime(rounded.time, balancedFrom: max(largest, .hour))
      return .object(try runtime.makeDuration(result))
    case .plain(let relativeTo, let calendar):
      let target = try runtime.target(of: record, relativeTo: relativeTo, calendar: calendar)
      let rounded = try runtime.differenceWithRounding(
        from: ISODateTime(date: relativeTo), to: target, settings: settings, calendar: calendar)
      let result = rounded.date.record.withTime(rounded.time, balancedFrom: largest)
      return .object(try runtime.makeDuration(result))
    case nil:
      break
    }
    if existing < .day || largest < .day {
      throw runtime.makeError(.rangeError, "Rounding years, months, or weeks needs a relativeTo")
    }
    let time = mode.round(
      record.dayAndTimeNanoseconds ?? 0, toIncrement: increment * smallest.nanoseconds)
    guard time.magnitude < DurationRecord.maximumTimeDuration.magnitude else {
      throw runtime.makeError(.rangeError, "The rounded duration is out of range")
    }
    return .object(try runtime.makeDuration(DurationRecord().withTime(time, balancedFrom: largest)))
  }

  /// The options of round or total: a string stands for an object with
  /// that string as its `shorthand` option, and undefined is a TypeError.
  mutating func unitOptions(_ value: JSValue, shorthand: String) throws(JSThrow) -> JSObject? {
    if value.isUndefined { throw makeError(.typeError, "The options are required") }
    guard value.string != nil else { return try temporalOptions(value) }
    let options = heap.makeObject(prototype: nil)
    try createDataPropertyOrThrow(options, heap.propertyKey(shorthand), value)
    return options
  }

  /// MaximumTemporalDurationRoundingIncrement and
  /// ValidateTemporalRoundingIncrement: an increment must divide the next
  /// unit up, and a date unit's must be 1 unless it is also the largest.
  ///
  /// Temporal section 7.5.36: <https://tc39.es/proposal-temporal/#sec-temporal-maximumtemporaldurationroundingincrement>
  mutating func validateIncrement(
    _ increment: Int128, smallest: TemporalUnit, largest: TemporalUnit
  ) throws(JSThrow) {
    let dividend: Int128? =
      switch smallest {
      case .year, .month, .week, .day: nil
      case .hour: 24
      case .minute, .second: 60
      case .millisecond, .microsecond, .nanosecond: 1_000
      }
    if let dividend, increment >= dividend || dividend % increment != 0 {
      throw makeError(.rangeError, "\(increment) does not divide a \(smallest.name) evenly")
    }
    if increment > 1, largest != smallest, smallest.isDateUnit {
      throw makeError(.rangeError, "A date unit can only be rounded to 1 unless it is the largest")
    }
  }
}

extension TemporalUnitChoice {
  /// The unit, or nil for auto.
  var unit: TemporalUnit? {
    guard case .unit(let unit) = self else { return nil }
    return unit
  }
}
