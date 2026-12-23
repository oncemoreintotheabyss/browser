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
    return .object(try runtime.makePlainDate(date))
  }

  /// Temporal.PlainDate.compare ( one, two ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.compare>
  static func plainDateCompare(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let one = try runtime.toTemporalDate(runtime.argument(call, 0), options: .undefined)
    let two = try runtime.toTemporalDate(runtime.argument(call, 1), options: .undefined)
    return .number(one < two ? -1 : one > two ? 1 : 0)
  }

  /// ToTemporalDate ( item [ , options ] ): a PlainDate's date, a property
  /// bag's resolved by the calendar and regulated by the overflow option,
  /// or an ISO 8601 date string's. ZonedDateTime objects are read as
  /// property bags until they exist.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-totemporaldate>
  mutating func toTemporalDate(_ item: JSValue, options: JSValue) throws(JSThrow) -> ISODate {
    if let date = plainDate(of: item) ?? plainDateTime(of: item)?.date {
      _ = try overflowOption(temporalOptions(options))
      return date
    }
    if let object = item.object {
      _ = try calendarWithISODefault(object)
      let fields = try calendarFields(object, isPartial: false)
      let isConstrained = try overflowOption(temporalOptions(options))
      return try isoDate(from: fields, isConstrained: isConstrained)
    }
    guard let string = item.string else {
      throw makeError(.typeError, "\(display(item)) is not a PlainDate or a string")
    }
    let text = heap.repairedSwiftString(of: string)
    guard let parsed = ISODateTimeParse.parse(text, as: .dateTime) else {
      throw makeError(.rangeError, "\(text) is not an ISO 8601 date string")
    }
    _ = try canonicalizeCalendar(parsed.calendar ?? "iso8601")
    _ = try overflowOption(temporalOptions(options))
    guard parsed.date.isWithinLimits else {
      throw makeError(.rangeError, "The date is out of range")
    }
    return parsed.date
  }
}
