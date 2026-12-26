import JSHeap

/// Temporal.PlainDate's static methods and ToTemporalDate.
extension JSRuntime {
  /// Temporal.PlainDate.from ( item [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.from>
  static func plainDateFrom(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let date = try runtime.toTemporalDate(
      runtime.argument(call, 0), options: runtime.argument(call, 1))
    return .object(try runtime.makePlainDate(date.date, calendar: date.calendar))
  }

  /// Temporal.PlainDate.compare ( one, two ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.compare>
  static func plainDateCompare(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let one = try runtime.toTemporalDate(runtime.argument(call, 0), options: .undefined).date
    let two = try runtime.toTemporalDate(runtime.argument(call, 1), options: .undefined).date
    return .number(one < two ? -1 : one > two ? 1 : 0)
  }

  /// ToTemporalDate ( item [ , options ] ): the date of a PlainDate,
  /// PlainDateTime, or ZonedDateTime, a property bag's resolved by the
  /// calendar and regulated by the overflow option, or an ISO 8601 date
  /// string's.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-totemporaldate>
  mutating func toTemporalDate(_ item: JSValue, options: JSValue) throws(JSThrow)
    -> CalendarISODate
  {
    let temporalDate =
      plainDate(of: item) ?? plainDateTime(of: item)?.date ?? zonedDateTime(of: item)?.dateTime.date
    if let date = temporalDate {
      _ = try overflowOption(temporalOptions(options))
      return CalendarISODate(date: date, calendar: calendarID(of: item))
    }
    if let object = item.object {
      let calendar = try calendarWithISODefault(object)
      let fields = try calendarFields(object, calendar: calendar, isPartial: false)
      let isConstrained = try overflowOption(temporalOptions(options))
      let date = try calendarDate(from: fields, calendar: calendar, isConstrained: isConstrained)
      return CalendarISODate(date: date, calendar: calendar)
    }
    guard let string = item.string else {
      throw makeError(.typeError, "\(display(item)) is not a PlainDate or a string")
    }
    let text = heap.repairedSwiftString(of: string)
    guard let parsed = ISODateTimeParse.parse(text, as: .dateTime) else {
      throw makeError(.rangeError, "\(text) is not an ISO 8601 date string")
    }
    let calendar = try canonicalizeCalendar(parsed.calendar ?? "iso8601")
    _ = try overflowOption(temporalOptions(options))
    guard parsed.date.isWithinLimits else {
      throw makeError(.rangeError, "The date is out of range")
    }
    return CalendarISODate(date: parsed.date, calendar: calendar)
  }
}
