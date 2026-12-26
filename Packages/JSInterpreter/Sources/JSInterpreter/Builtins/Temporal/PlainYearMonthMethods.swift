import JSHeap

/// Temporal.PlainYearMonth.prototype's with, add, and subtract.
extension JSRuntime {
  /// Temporal.PlainYearMonth.prototype.with ( temporalYearMonthLike [ ,
  /// options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainyearmonth.prototype.with>
  static func plainYearMonthWith(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainYearMonth(call, "with")
    let item = runtime.argument(call, 0)
    guard try runtime.isPartialTemporalObject(item), let object = item.object else {
      throw runtime.makeError(.typeError, "with needs an object of year and month fields")
    }
    let calendar = runtime.calendarID(of: call.this)
    let partial = try runtime.calendarFields(
      object, calendar: calendar, dateNames: ["month", "monthCode", "year"], isPartial: true)
    let fields = CalendarFields(yearMonthOf: date, calendar: calendar)
      .merging(partial, calendar: calendar)
    let isConstrained = try runtime.overflowOption(
      runtime.temporalOptions(runtime.argument(call, 1)))
    let result = try runtime.calendarYearMonth(
      from: fields, calendar: calendar, isConstrained: isConstrained)
    return .object(try runtime.makePlainYearMonth(result, calendar: calendar))
  }

  /// Temporal.PlainYearMonth.prototype.add ( temporalDurationLike [ ,
  /// options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainyearmonth.prototype.add>
  static func plainYearMonthAdd(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainYearMonth(call, "add")
    return .object(try runtime.addDuration(toYearMonth: date, call, isSubtraction: false))
  }

  /// Temporal.PlainYearMonth.prototype.subtract ( temporalDurationLike [
  /// , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainyearmonth.prototype.subtract>
  static func plainYearMonthSubtract(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let date = try runtime.thisPlainYearMonth(call, "subtract")
    return .object(try runtime.addDuration(toYearMonth: date, call, isSubtraction: true))
  }

  /// AddDurationToYearMonth: the years and months added from the first
  /// of the month, and the month of the date they reach. A duration with
  /// any smaller unit is a RangeError.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-adddurationtoyearmonth>
  private mutating func addDuration(
    toYearMonth yearMonth: ISODate, _ call: HostCall, isSubtraction: Bool
  ) throws(JSThrow) -> JSObject {
    let input = try toTemporalDuration(argument(call, 0))
    let duration = isSubtraction ? input.negated : input
    let isConstrained = try overflowOption(temporalOptions(argument(call, 1)))
    let calendar = calendarID(of: call.this)
    var fields = CalendarFields(yearMonthOf: yearMonth, calendar: calendar)
    fields.day = 1
    let start = try calendarDate(from: fields, calendar: calendar, isConstrained: true)
    guard duration.weeks == 0, duration.dayAndTimeNanoseconds == 0 else {
      throw makeError(.rangeError, "Only years and months can be added to a PlainYearMonth")
    }
    let yearsAndMonths = DateDuration(years: Int(duration.years), months: Int(duration.months))
    guard
      let added = start.adding(yearsAndMonths, isConstrained: isConstrained, calendar: calendar)
    else { throw makeError(.rangeError, "The resulting date is out of range or invalid") }
    let result = try calendarYearMonth(
      from: CalendarFields(yearMonthOf: added, calendar: calendar), calendar: calendar,
      isConstrained: isConstrained)
    return try makePlainYearMonth(result, calendar: calendar)
  }
}
