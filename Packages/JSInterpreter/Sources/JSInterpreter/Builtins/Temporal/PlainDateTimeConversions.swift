import JSHeap

/// Temporal.PlainDateTime's static methods and ToTemporalDateTime.
extension JSRuntime {
  /// Temporal.PlainDateTime.from ( item [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.from>
  static func plainDateTimeFrom(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let dateTime = try runtime.toTemporalDateTime(
      runtime.argument(call, 0), options: runtime.argument(call, 1))
    return .object(try runtime.makePlainDateTime(dateTime))
  }

  /// Temporal.PlainDateTime.compare ( one, two ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.compare>
  static func plainDateTimeCompare(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let one = try runtime.toTemporalDateTime(runtime.argument(call, 0), options: .undefined)
    let two = try runtime.toTemporalDateTime(runtime.argument(call, 1), options: .undefined)
    return .number(one < two ? -1 : one > two ? 1 : 0)
  }

  /// ToTemporalDateTime ( item [ , options ] ): a PlainDateTime's date and
  /// time, a ZonedDateTime's wall-clock date and time, a PlainDate's at
  /// midnight, a property bag's resolved by the calendar and regulated by
  /// the overflow option, or an ISO 8601 date-time string's.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-totemporaldatetime>
  mutating func toTemporalDateTime(_ item: JSValue, options: JSValue) throws(JSThrow)
    -> ISODateTime
  {
    let dateTime = try unlimitedDateTime(item, options: options)
    guard dateTime.isWithinLimits else {
      throw makeError(.rangeError, "The date-time is out of range")
    }
    return dateTime
  }

  /// ToTemporalDateTime up to its last step, CreateTemporalDateTime,
  /// which checks the limits.
  private mutating func unlimitedDateTime(_ item: JSValue, options: JSValue) throws(JSThrow)
    -> ISODateTime
  {
    let temporalDateTime =
      plainDateTime(of: item) ?? zonedDateTime(of: item)?.dateTime
      ?? plainDate(of: item).map { ISODateTime(date: $0) }
    if let dateTime = temporalDateTime {
      _ = try overflowOption(temporalOptions(options))
      return dateTime
    }
    if let object = item.object {
      _ = try calendarWithISODefault(object)
      let fields = try calendarFields(object, includesTime: true, isPartial: false)
      let isConstrained = try overflowOption(temporalOptions(options))
      return try isoDateTime(from: fields, isConstrained: isConstrained)
    }
    guard let string = item.string else {
      throw makeError(.typeError, "\(display(item)) is not a PlainDateTime or a string")
    }
    let text = heap.repairedSwiftString(of: string)
    guard let parsed = ISODateTimeParse.parse(text, as: .dateTime) else {
      throw makeError(.rangeError, "\(text) is not an ISO 8601 date-time string")
    }
    _ = try canonicalizeCalendar(parsed.calendar ?? "iso8601")
    _ = try overflowOption(temporalOptions(options))
    return ISODateTime(date: parsed.date, time: parsed.time ?? TimeRecord())
  }

  /// InterpretTemporalDateTimeFields: the date from the calendar's
  /// fields and the time regulated, each by the overflow option.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-interprettemporaldatetimefields>
  mutating func isoDateTime(from fields: CalendarFields, isConstrained: Bool) throws(JSThrow)
    -> ISODateTime
  {
    let date = try isoDate(from: fields, isConstrained: isConstrained)
    let time = try regulatedTime(fields.timeValues, isConstrained: isConstrained)
    return ISODateTime(date: date, time: time)
  }
}
