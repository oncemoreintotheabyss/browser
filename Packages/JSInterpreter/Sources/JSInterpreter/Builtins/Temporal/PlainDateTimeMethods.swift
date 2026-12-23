import JSHeap

/// Temporal.PlainDateTime.prototype's add, subtract, with, withCalendar,
/// withPlainTime, round, and equals.
extension JSRuntime {
  /// Temporal.PlainDateTime.prototype.add ( temporalDurationLike [ ,
  /// options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.prototype.add>
  static func plainDateTimeAdd(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let dateTime = try runtime.thisPlainDateTime(call, "add")
    return .object(try runtime.addDuration(to: dateTime, call, isSubtraction: false))
  }

  /// Temporal.PlainDateTime.prototype.subtract ( temporalDurationLike [ ,
  /// options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.prototype.subtract>
  static func plainDateTimeSubtract(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let dateTime = try runtime.thisPlainDateTime(call, "subtract")
    return .object(try runtime.addDuration(to: dateTime, call, isSubtraction: true))
  }

  /// AddDurationToDateTime: the time and days first, carrying whole days,
  /// then the date part in the calendar.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-adddurationtodatetime>
  private mutating func addDuration(to dateTime: ISODateTime, _ call: HostCall, isSubtraction: Bool)
    throws(JSThrow) -> JSObject
  {
    var duration = try toTemporalDuration(argument(call, 0))
    if isSubtraction { duration = duration.negated }
    let isConstrained = try overflowOption(temporalOptions(argument(call, 1)))
    let time = ISODateTime(date: ISODate(epochDays: 0), time: dateTime.time)
      .adding(nanoseconds: duration.dayAndTimeNanoseconds ?? 0)
    var dateDuration = duration.dateDuration
    dateDuration.days = time.date.epochDays
    guard let date = dateTime.date.adding(dateDuration, isConstrained: isConstrained) else {
      throw makeError(.rangeError, "The resulting date is out of range or invalid")
    }
    return try makePlainDateTime(ISODateTime(date: date, time: time.time))
  }

  /// Temporal.PlainDateTime.prototype.with ( temporalDateTimeLike [ ,
  /// options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.prototype.with>
  static func plainDateTimeWith(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let dateTime = try runtime.thisPlainDateTime(call, "with")
    let item = runtime.argument(call, 0)
    guard try runtime.isPartialTemporalObject(item), let object = item.object else {
      throw runtime.makeError(.typeError, "with needs an object of date and time fields")
    }
    let partial = try runtime.calendarFields(object, includesTime: true, isPartial: true)
    let fields = CalendarFields(dateTime.date, time: dateTime.time).merging(partial)
    let isConstrained = try runtime.overflowOption(
      runtime.temporalOptions(runtime.argument(call, 1)))
    let result = try runtime.isoDateTime(from: fields, isConstrained: isConstrained)
    return .object(try runtime.makePlainDateTime(result))
  }

  /// Temporal.PlainDateTime.prototype.withCalendar ( calendarLike ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.prototype.withcalendar>
  static func plainDateTimeWithCalendar(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let dateTime = try runtime.thisPlainDateTime(call, "withCalendar")
    _ = try runtime.toTemporalCalendarIdentifier(runtime.argument(call, 0))
    return .object(try runtime.makePlainDateTime(dateTime))
  }

  /// Temporal.PlainDateTime.prototype.withPlainTime ( [ plainTimeLike ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.prototype.withplaintime>
  static func plainDateTimeWithPlainTime(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    var dateTime = try runtime.thisPlainDateTime(call, "withPlainTime")
    dateTime.time = try runtime.timeOrMidnight(runtime.argument(call, 0))
    return .object(try runtime.makePlainDateTime(dateTime))
  }

  /// Temporal.PlainDateTime.prototype.round ( roundTo ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.prototype.round>
  static func plainDateTimeRound(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let dateTime = try runtime.thisPlainDateTime(call, "round")
    let options = try runtime.unitOptions(runtime.argument(call, 0), shorthand: "smallestUnit")
    let increment = try runtime.roundingIncrement(options)
    let mode = try runtime.roundingMode(options, fallback: .halfExpand)
    guard let smallest = try runtime.unitOption(options, "smallestUnit")?.unit,
      smallest >= .day
    else {
      throw runtime.makeError(.rangeError, "round needs a smallestUnit of days or smaller")
    }
    if smallest == .day {
      guard increment == 1 else {
        throw runtime.makeError(.rangeError, "A day can only be rounded to an increment of 1")
      }
    } else {
      try runtime.validateIncrement(increment, smallest: smallest, largest: smallest)
    }
    let rounded = dateTime.rounded(toIncrement: increment * smallest.nanoseconds, mode: mode)
    return .object(try runtime.makePlainDateTime(rounded))
  }

  /// Temporal.PlainDateTime.prototype.equals ( other ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime.prototype.equals>
  static func plainDateTimeEquals(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let dateTime = try runtime.thisPlainDateTime(call, "equals")
    let other = try runtime.toTemporalDateTime(runtime.argument(call, 0), options: .undefined)
    return .boolean(dateTime == other)
  }
}
