import JSHeap

/// Temporal.Duration.from and Temporal.Duration.compare.
extension JSRuntime {
  /// Temporal.Duration.from ( item ).
  ///
  /// Temporal section 7.2.2: <https://tc39.es/proposal-temporal/#sec-temporal.duration.from>
  static func durationFrom(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .object(try runtime.makeDuration(try runtime.toTemporalDuration(runtime.argument(call, 0))))
  }

  /// Temporal.Duration.compare ( one, two [ , options ] ): with a zoned
  /// relativeTo and a date unit, the exact times each reaches; otherwise
  /// years, months, and weeks need a plain relativeTo date, and a day is
  /// 24 hours.
  ///
  /// Temporal section 7.2.3: <https://tc39.es/proposal-temporal/#sec-temporal.duration.compare>
  static func durationCompare(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let one = try runtime.toTemporalDuration(runtime.argument(call, 0))
    let two = try runtime.toTemporalDuration(runtime.argument(call, 1))
    let options = try runtime.temporalOptions(runtime.argument(call, 2))
    let relativeTo = try runtime.relativeToOption(options)
    if one == two { return .number(0) }
    if case .zoned(let zoned) = relativeTo,
      one.defaultLargestUnit.isDateUnit || two.defaultLargestUnit.isDateUnit
    {
      let first = try runtime.addZoned(zoned, one.internalDuration, isConstrained: true)
      let second = try runtime.addZoned(zoned, two.internalDuration, isConstrained: true)
      return .number(first < second ? -1 : first > second ? 1 : 0)
    }
    var firstDays = Int128(one.days)
    var secondDays = Int128(two.days)
    if one.defaultLargestUnit < .day || two.defaultLargestUnit < .day {
      guard case .plain(let relativeTo, let calendar) = relativeTo else {
        throw runtime.makeError(
          .rangeError, "Comparing years, months, or weeks needs a relativeTo option")
      }
      firstDays = try runtime.days(
        of: one.calendarDuration, relativeTo: relativeTo, calendar: calendar)
      secondDays = try runtime.days(
        of: two.calendarDuration, relativeTo: relativeTo, calendar: calendar)
    }
    let first = one.timeNanoseconds + firstDays * TemporalUnit.day.nanoseconds
    let second = two.timeNanoseconds + secondDays * TemporalUnit.day.nanoseconds
    // Add24HourDaysToTimeDuration's limit.
    let limit = DurationRecord.maximumTimeDuration.magnitude
    guard first.magnitude < limit, second.magnitude < limit else {
      throw runtime.makeError(.rangeError, "The durations are too long to compare")
    }
    return .number(first < second ? -1 : first > second ? 1 : 0)
  }

  /// ToTemporalDuration: a duration's fields, an ISO 8601 duration
  /// string's, or a duration-like object's; a RangeError when they are out
  /// of range.
  ///
  /// Temporal section 7.5.13: <https://tc39.es/proposal-temporal/#sec-temporal-totemporalduration>
  mutating func toTemporalDuration(_ item: JSValue) throws(JSThrow) -> DurationRecord {
    if let record = durationRecord(of: item) { return record }
    var record = DurationRecord()
    if item.isObject {
      let partial = try partialDurationRecord(item)
      for (index, value) in partial.enumerated() {
        if let value { record.values[index] = value }
      }
    } else {
      guard let string = item.string else {
        throw makeError(.typeError, "\(display(item)) is not a duration or a duration string")
      }
      let text = heap.repairedSwiftString(of: string)
      guard let parsed = DurationStringParser.parse(text) else {
        throw makeError(.rangeError, "\(text) is not a duration string")
      }
      record = parsed
    }
    guard record.isValid else { throw makeError(.rangeError, "The duration is out of range") }
    return record
  }
}
