import JSHeap

/// Temporal.PlainDate.prototype's add, subtract, with, withCalendar, and
/// equals.
extension JSRuntime {
  /// Temporal.PlainDate.prototype.add ( temporalDurationLike [ , options ]
  /// ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.add>
  static func plainDateAdd(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let date = try runtime.thisPlainDate(call, "add")
    return .object(try runtime.addDuration(to: date, call, isSubtraction: false))
  }

  /// Temporal.PlainDate.prototype.subtract ( temporalDurationLike [ ,
  /// options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.subtract>
  static func plainDateSubtract(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let date = try runtime.thisPlainDate(call, "subtract")
    return .object(try runtime.addDuration(to: date, call, isSubtraction: true))
  }

  /// AddDurationToDate: the duration's date fields, and its time as whole
  /// days, added in the calendar.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-adddurationtodate>
  private mutating func addDuration(to date: ISODate, _ call: HostCall, isSubtraction: Bool)
    throws(JSThrow) -> JSObject
  {
    let duration = try toTemporalDuration(argument(call, 0))
    let dateDuration = (isSubtraction ? duration.negated : duration).dateDuration
    let isConstrained = try overflowOption(temporalOptions(argument(call, 1)))
    let calendar = calendarID(of: call.this)
    guard
      let result = date.adding(dateDuration, isConstrained: isConstrained, calendar: calendar)
    else { throw makeError(.rangeError, "The resulting date is out of range or invalid") }
    return try makePlainDate(result, calendar: calendar)
  }

  /// Temporal.PlainDate.prototype.with ( temporalDateLike [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.with>
  static func plainDateWith(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let date = try runtime.thisPlainDate(call, "with")
    let item = runtime.argument(call, 0)
    guard try runtime.isPartialTemporalObject(item), let object = item.object else {
      throw runtime.makeError(.typeError, "with needs an object of date fields")
    }
    let calendar = runtime.calendarID(of: call.this)
    let partial = try runtime.calendarFields(object, calendar: calendar, isPartial: true)
    let fields = CalendarFields(date, calendar: calendar).merging(partial, calendar: calendar)
    let isConstrained = try runtime.overflowOption(
      runtime.temporalOptions(runtime.argument(call, 1)))
    let result = try runtime.calendarDate(
      from: fields, calendar: calendar, isConstrained: isConstrained)
    return .object(try runtime.makePlainDate(result, calendar: calendar))
  }

  /// Temporal.PlainDate.prototype.withCalendar ( calendarLike ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.withcalendar>
  static func plainDateWithCalendar(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainDate(call, "withCalendar")
    let calendar = try runtime.toTemporalCalendarIdentifier(runtime.argument(call, 0))
    return .object(try runtime.makePlainDate(date, calendar: calendar))
  }

  /// Temporal.PlainDate.prototype.toPlainYearMonth ( ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.toplainyearmonth>
  static func plainDateToPlainYearMonth(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainDate(call, "toPlainYearMonth")
    let calendar = runtime.calendarID(of: call.this)
    let fields = CalendarFields(yearMonthOf: date, calendar: calendar)
    let result = try runtime.calendarYearMonth(
      from: fields, calendar: calendar, isConstrained: true)
    return .object(try runtime.makePlainYearMonth(result, calendar: calendar))
  }

  /// Temporal.PlainDate.prototype.toPlainMonthDay ( ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.toplainmonthday>
  static func plainDateToPlainMonthDay(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainDate(call, "toPlainMonthDay")
    let calendar = runtime.calendarID(of: call.this)
    let fields = CalendarFields(monthDayOf: date, calendar: calendar)
    let result = try runtime.calendarMonthDay(from: fields, calendar: calendar, isConstrained: true)
    return .object(try runtime.makePlainMonthDay(result, calendar: calendar))
  }

  /// Temporal.PlainDate.prototype.equals ( other ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate.prototype.equals>
  static func plainDateEquals(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let date = try runtime.thisPlainDate(call, "equals")
    let other = try runtime.toTemporalDate(runtime.argument(call, 0), options: .undefined)
    return .boolean(date == other.date && runtime.calendarID(of: call.this) == other.calendar)
  }
}
