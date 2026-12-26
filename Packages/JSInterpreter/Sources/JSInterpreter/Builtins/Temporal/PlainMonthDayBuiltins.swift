import JSHeap

/// Temporal.PlainMonthDay: a day of a month, with no year, time, or time
/// zone, in the ISO 8601 calendar.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-plainmonthday-objects>
extension JSRuntime {
  mutating func installPlainMonthDayBuiltins(
    _ context: inout RealmContext, on temporal: JSObject
  ) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.temporalPlainMonthDayPrototype] = prototype
    let constructor = defineConstructor(
      "PlainMonthDay", 2, prototype: prototype, context, on: temporal,
      Self.plainMonthDayConstructor)
    defineMethod(constructor, "from", 1, context, Self.plainMonthDayFrom)
    installCalendarGetters(context, on: prototype, only: ["calendarId", "day", "monthCode"]) {
      runtime, call, name throws(JSThrow) in
      try runtime.thisPlainMonthDay(call, name)
    }
    defineMethod(prototype, "equals", 1, context, Self.plainMonthDayEquals)
    defineMethod(prototype, "toJSON", 0, context, Self.plainMonthDayToJSON)
    defineMethod(prototype, "toLocaleString", 0, context, Self.plainMonthDayToLocaleString)
    defineMethod(prototype, "toPlainDate", 1, context, Self.plainMonthDayToPlainDate)
    defineMethod(prototype, "toString", 0, context, Self.plainMonthDayToString)
    defineMethod(prototype, "valueOf", 0, context) { runtime, _ throws(JSThrow) in
      throw runtime.makeError(
        .typeError, "Temporal.PlainMonthDay cannot be converted to a primitive; use equals")
    }
    defineMethod(prototype, "with", 1, context, Self.plainMonthDayWith)
    defineToStringTag(prototype, "Temporal.PlainMonthDay")
  }

  /// Temporal.PlainMonthDay ( isoMonth, isoDay [ , calendar [ ,
  /// referenceISOYear ] ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainmonthday>
  static func plainMonthDayConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Temporal.PlainMonthDay requires 'new'")
    }
    let month = try runtime.toIntegerWithTruncation(runtime.argument(call, 0))
    let day = try runtime.toIntegerWithTruncation(runtime.argument(call, 1))
    let calendar = try runtime.requireCalendarArgument(runtime.argument(call, 2))
    let referenceYear = runtime.argument(call, 3)
    let year =
      referenceYear.isUndefined ? 1972 : try runtime.toIntegerWithTruncation(referenceYear)
    let date = ISODate(
      year: clampedInteger(year), month: clampedInteger(month), day: clampedInteger(day))
    guard date.isValid else { throw runtime.makeError(.rangeError, "The date is invalid") }
    let prototype = try runtime.prototype(from: call.newTarget) {
      $0[.temporalPlainMonthDayPrototype]
    }
    return .object(try runtime.makePlainMonthDay(date, calendar: calendar, prototype: prototype))
  }

  /// CreateTemporalMonthDay: a RangeError unless the date is within the
  /// limits.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-createtemporalmonthday>
  mutating func makePlainMonthDay(
    _ date: ISODate, calendar: String = "iso8601", prototype: JSObject? = nil
  ) throws(JSThrow) -> JSObject {
    guard date.isWithinLimits else { throw makeError(.rangeError, "The date is out of range") }
    return makeObject(
      prototype: prototype ?? currentRealm[.temporalPlainMonthDayPrototype],
      slots: .temporalPlainMonthDay,
      values: [date.year, date.month, date.day].map { .number(Double($0)) }
        + [stringValue(calendar.utf16)])
  }

  /// RequireInternalSlot(monthDay, [[InitializedTemporalMonthDay]]): its
  /// date.
  mutating func thisPlainMonthDay(_ call: HostCall, _ method: String) throws(JSThrow)
    -> ISODate
  {
    guard let date = isoDate(of: call.this, .temporalPlainMonthDay) else {
      throw makeError(
        .typeError,
        "Temporal.PlainMonthDay.prototype.\(method) called on an incompatible receiver")
    }
    return date
  }
}
