import JSHeap

/// Temporal.PlainMonthDay's from, ToTemporalMonthDay, and the
/// prototype's methods.
extension JSRuntime {
  /// Temporal.PlainMonthDay.from ( item [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainmonthday.from>
  static func plainMonthDayFrom(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.toTemporalMonthDay(
      runtime.argument(call, 0), options: runtime.argument(call, 1))
    return .object(try runtime.makePlainMonthDay(date.date, calendar: date.calendar))
  }

  /// Temporal.PlainMonthDay.prototype.with ( temporalMonthDayLike [ ,
  /// options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainmonthday.prototype.with>
  static func plainMonthDayWith(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainMonthDay(call, "with")
    let item = runtime.argument(call, 0)
    guard try runtime.isPartialTemporalObject(item), let object = item.object else {
      throw runtime.makeError(.typeError, "with needs an object of month and day fields")
    }
    let calendar = runtime.calendarID(of: call.this)
    let partial = try runtime.calendarFields(object, calendar: calendar, isPartial: true)
    let fields = CalendarFields(monthDayOf: date, calendar: calendar)
      .merging(partial, calendar: calendar)
    let isConstrained = try runtime.overflowOption(
      runtime.temporalOptions(runtime.argument(call, 1)))
    let result = try runtime.calendarMonthDay(
      from: fields, calendar: calendar, isConstrained: isConstrained)
    return .object(try runtime.makePlainMonthDay(result, calendar: calendar))
  }

  /// Temporal.PlainMonthDay.prototype.equals ( other ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainmonthday.prototype.equals>
  static func plainMonthDayEquals(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainMonthDay(call, "equals")
    let other = try runtime.toTemporalMonthDay(runtime.argument(call, 0), options: .undefined)
    return .boolean(date == other.date && runtime.calendarID(of: call.this) == other.calendar)
  }

  /// Temporal.PlainMonthDay.prototype.toPlainDate ( item ): the day in
  /// the year `item` gives, constrained.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainmonthday.prototype.toplaindate>
  static func plainMonthDayToPlainDate(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainMonthDay(call, "toPlainDate")
    guard let item = runtime.argument(call, 0).object else {
      throw runtime.makeError(.typeError, "toPlainDate needs an object with a year")
    }
    let calendar = runtime.calendarID(of: call.this)
    let input = try runtime.calendarFields(
      item, calendar: calendar, dateNames: ["year"], isPartial: false)
    let fields = CalendarFields(monthDayOf: date, calendar: calendar)
      .merging(input, calendar: calendar)
    let result = try runtime.calendarDate(from: fields, calendar: calendar, isConstrained: true)
    return .object(try runtime.makePlainDate(result, calendar: calendar))
  }

  /// ToTemporalMonthDay ( item [ , options ] ): a PlainMonthDay's date,
  /// a property bag's resolved by the calendar and regulated by the
  /// overflow option, or an ISO 8601 string's, in the reference year
  /// 1972.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-totemporalmonthday>
  mutating func toTemporalMonthDay(_ item: JSValue, options: JSValue) throws(JSThrow)
    -> CalendarISODate
  {
    if let date = isoDate(of: item, .temporalPlainMonthDay) {
      _ = try overflowOption(temporalOptions(options))
      return CalendarISODate(date: date, calendar: calendarID(of: item))
    }
    if let object = item.object {
      let calendar = try calendarWithISODefault(object)
      let fields = try calendarFields(object, calendar: calendar, isPartial: false)
      let isConstrained = try overflowOption(temporalOptions(options))
      let date = try calendarMonthDay(
        from: fields, calendar: calendar, isConstrained: isConstrained)
      return CalendarISODate(date: date, calendar: calendar)
    }
    guard let string = item.string else {
      throw makeError(.typeError, "\(display(item)) is not a PlainMonthDay or a string")
    }
    let text = heap.repairedSwiftString(of: string)
    guard let parsed = ISODateTimeParse.monthDay(text) else {
      throw makeError(.rangeError, "\(text) is not an ISO 8601 month and day string")
    }
    let calendar = try canonicalizeCalendar(parsed.calendar ?? "iso8601")
    _ = try overflowOption(temporalOptions(options))
    guard calendar != "iso8601" else {
      let date = ISODate(year: 1972, month: parsed.date.month, day: parsed.date.day)
      return CalendarISODate(date: date, calendar: calendar)
    }
    guard parsed.date.isWithinLimits else {
      throw makeError(.rangeError, "The date is out of range")
    }
    let fields = CalendarFields(monthDayOf: parsed.date, calendar: calendar)
    let date = try calendarMonthDay(from: fields, calendar: calendar, isConstrained: true)
    return CalendarISODate(date: date, calendar: calendar)
  }
}
