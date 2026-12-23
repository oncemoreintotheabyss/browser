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
    return .object(try runtime.makePlainMonthDay(date))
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
    let partial = try runtime.calendarFields(object, isPartial: true)
    let fields = CalendarFields(monthDayOf: date).merging(partial)
    let isConstrained = try runtime.overflowOption(
      runtime.temporalOptions(runtime.argument(call, 1)))
    let result = try runtime.isoMonthDay(from: fields, isConstrained: isConstrained)
    return .object(try runtime.makePlainMonthDay(result))
  }

  /// Temporal.PlainMonthDay.prototype.equals ( other ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainmonthday.prototype.equals>
  static func plainMonthDayEquals(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainMonthDay(call, "equals")
    let other = try runtime.toTemporalMonthDay(runtime.argument(call, 0), options: .undefined)
    return .boolean(date == other)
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
    let input = try runtime.calendarFields(item, dateNames: ["year"], isPartial: false)
    let fields = CalendarFields(monthDayOf: date).merging(input)
    return .object(
      try runtime.makePlainDate(runtime.isoDate(from: fields, isConstrained: true)))
  }

  /// ToTemporalMonthDay ( item [ , options ] ): a PlainMonthDay's date,
  /// a property bag's resolved by the calendar and regulated by the
  /// overflow option, or an ISO 8601 string's, in the reference year
  /// 1972.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-totemporalmonthday>
  mutating func toTemporalMonthDay(_ item: JSValue, options: JSValue) throws(JSThrow)
    -> ISODate
  {
    if let date = isoDate(of: item, .temporalPlainMonthDay) {
      _ = try overflowOption(temporalOptions(options))
      return date
    }
    if let object = item.object {
      _ = try calendarWithISODefault(object)
      let fields = try calendarFields(object, isPartial: false)
      let isConstrained = try overflowOption(temporalOptions(options))
      return try isoMonthDay(from: fields, isConstrained: isConstrained)
    }
    guard let string = item.string else {
      throw makeError(.typeError, "\(display(item)) is not a PlainMonthDay or a string")
    }
    let text = heap.repairedSwiftString(of: string)
    guard let parsed = ISODateTimeParse.monthDay(text) else {
      throw makeError(.rangeError, "\(text) is not an ISO 8601 month and day string")
    }
    _ = try canonicalizeCalendar(parsed.calendar ?? "iso8601")
    _ = try overflowOption(temporalOptions(options))
    return ISODate(year: 1972, month: parsed.date.month, day: parsed.date.day)
  }
}
