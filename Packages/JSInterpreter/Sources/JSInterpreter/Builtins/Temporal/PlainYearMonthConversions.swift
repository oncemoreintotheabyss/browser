import JSHeap

/// Temporal.PlainYearMonth's static methods, ToTemporalYearMonth, and
/// the prototype's equals and toPlainDate.
extension JSRuntime {
  /// Temporal.PlainYearMonth.from ( item [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainyearmonth.from>
  static func plainYearMonthFrom(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.toTemporalYearMonth(
      runtime.argument(call, 0), options: runtime.argument(call, 1))
    return .object(try runtime.makePlainYearMonth(date))
  }

  /// Temporal.PlainYearMonth.compare ( one, two ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainyearmonth.compare>
  static func plainYearMonthCompare(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let one = try runtime.toTemporalYearMonth(runtime.argument(call, 0), options: .undefined)
    let two = try runtime.toTemporalYearMonth(runtime.argument(call, 1), options: .undefined)
    return .number(one < two ? -1 : one > two ? 1 : 0)
  }

  /// Temporal.PlainYearMonth.prototype.equals ( other ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainyearmonth.prototype.equals>
  static func plainYearMonthEquals(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainYearMonth(call, "equals")
    let other = try runtime.toTemporalYearMonth(runtime.argument(call, 0), options: .undefined)
    return .boolean(date == other)
  }

  /// Temporal.PlainYearMonth.prototype.toPlainDate ( item ): the month's
  /// date on the day `item` gives, constrained.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainyearmonth.prototype.toplaindate>
  static func plainYearMonthToPlainDate(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainYearMonth(call, "toPlainDate")
    guard let item = runtime.argument(call, 0).object else {
      throw runtime.makeError(.typeError, "toPlainDate needs an object with a day")
    }
    let input = try runtime.calendarFields(item, dateNames: ["day"], isPartial: false)
    let fields = CalendarFields(yearMonthOf: date).merging(input)
    return .object(
      try runtime.makePlainDate(runtime.isoDate(from: fields, isConstrained: true)))
  }

  /// ToTemporalYearMonth ( item [ , options ] ): a PlainYearMonth's date,
  /// a property bag's resolved by the calendar and regulated by the
  /// overflow option, or an ISO 8601 string's, on the first of the month.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-totemporalyearmonth>
  mutating func toTemporalYearMonth(_ item: JSValue, options: JSValue) throws(JSThrow)
    -> ISODate
  {
    if let date = isoDate(of: item, .temporalPlainYearMonth) {
      _ = try overflowOption(temporalOptions(options))
      return date
    }
    if let object = item.object {
      _ = try calendarWithISODefault(object)
      let fields = try calendarFields(
        object, dateNames: ["month", "monthCode", "year"], isPartial: false)
      let isConstrained = try overflowOption(temporalOptions(options))
      return try isoYearMonth(from: fields, isConstrained: isConstrained)
    }
    guard let string = item.string else {
      throw makeError(.typeError, "\(display(item)) is not a PlainYearMonth or a string")
    }
    let text = heap.repairedSwiftString(of: string)
    guard let parsed = ISODateTimeParse.yearMonth(text) else {
      throw makeError(.rangeError, "\(text) is not an ISO 8601 year and month string")
    }
    _ = try canonicalizeCalendar(parsed.calendar ?? "iso8601")
    _ = try overflowOption(temporalOptions(options))
    guard parsed.date.isYearMonthWithinLimits else {
      throw makeError(.rangeError, "The year and month are out of range")
    }
    return ISODate(year: parsed.date.year, month: parsed.date.month, day: 1)
  }
}
