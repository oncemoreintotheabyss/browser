import JSHeap

/// Temporal.ZonedDateTime.prototype.round.
extension JSRuntime {
  /// Temporal.ZonedDateTime.prototype.round ( roundTo ): the wall-clock
  /// time rounded, keeping the offset where the zone allows; a day rounds
  /// by the day's real length.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.prototype.round>
  static func zonedDateTimeRound(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    var zoned = try runtime.thisZonedDateTime(call, "round")
    let options = try runtime.unitOptions(runtime.argument(call, 0), shorthand: "smallestUnit")
    let increment = try runtime.roundingIncrement(options)
    let mode = try runtime.roundingMode(options, fallback: .halfExpand)
    guard case .unit(let unit) = try runtime.unitOption(options, "smallestUnit"),
      unit >= .day
    else { throw runtime.makeError(.rangeError, "smallestUnit must be a day or a time unit") }
    if unit == .day {
      guard increment == 1 else {
        throw runtime.makeError(.rangeError, "A day can only be rounded to 1")
      }
    } else {
      try runtime.validateIncrement(increment, smallest: unit, largest: unit)
    }
    if unit == .nanosecond, increment == 1 { return .object(try runtime.makeZonedDateTime(zoned)) }
    zoned.epochNanoseconds =
      unit == .day
      ? try runtime.roundedToDay(zoned, mode: mode)
      : try runtime.rounded(zoned, toIncrement: increment * unit.nanoseconds, mode: mode)
    return .object(try runtime.makeZonedDateTime(zoned))
  }

  /// Rounding to a day: the start of this day or the next, by how far
  /// into the day the time is.
  private mutating func roundedToDay(_ zoned: ZonedDateTime, mode: RoundingMode)
    throws(JSThrow) -> Int128
  {
    let today = zoned.dateTime.date
    guard let start = zoned.timeZone.startOfDay(today),
      let end = zoned.timeZone.startOfDay(ISODate(epochDays: today.epochDays + 1))
    else { throw makeError(.rangeError, "The day is out of range") }
    let progress = zoned.epochNanoseconds - start
    return start + mode.round(progress, toIncrement: end - start)
  }

  /// Rounding to a time unit: the wall-clock time rounded, then placed
  /// in the zone preferring the offset it had.
  private mutating func rounded(
    _ zoned: ZonedDateTime, toIncrement increment: Int128, mode: RoundingMode
  ) throws(JSThrow) -> Int128 {
    let dateTime = zoned.dateTime.rounded(toIncrement: increment, mode: mode)
    var resolution = OffsetResolution(behaviour: .option(zoned.offsetNanoseconds))
    resolution.offsetOption = .prefer
    return try interpretISODateTimeOffset(
      dateTime.date, dateTime.time, in: zoned.timeZone, resolution)
  }
}
