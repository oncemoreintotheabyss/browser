import JSHeap

/// Temporal.PlainYearMonth: a month of a year, with no day, time, or time
/// zone, in the ISO 8601 calendar.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-plainyearmonth-objects>
extension JSRuntime {
  mutating func installPlainYearMonthBuiltins(
    _ context: inout RealmContext, on temporal: JSObject
  ) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.temporalPlainYearMonthPrototype] = prototype
    let constructor = defineConstructor(
      "PlainYearMonth", 2, prototype: prototype, context, on: temporal,
      Self.plainYearMonthConstructor)
    defineMethod(constructor, "compare", 2, context, Self.plainYearMonthCompare)
    defineMethod(constructor, "from", 1, context, Self.plainYearMonthFrom)
    let getters: Set<String> = [
      "calendarId", "daysInMonth", "daysInYear", "era", "eraYear", "inLeapYear", "month",
      "monthCode", "monthsInYear", "year",
    ]
    installCalendarGetters(context, on: prototype, only: getters) {
      runtime, call, name throws(JSThrow) in
      try runtime.thisPlainYearMonth(call, name)
    }
    defineMethod(prototype, "add", 1, context, Self.plainYearMonthAdd)
    defineMethod(prototype, "equals", 1, context, Self.plainYearMonthEquals)
    defineMethod(prototype, "since", 1, context, Self.plainYearMonthSince)
    defineMethod(prototype, "subtract", 1, context, Self.plainYearMonthSubtract)
    defineMethod(prototype, "toJSON", 0, context, Self.plainYearMonthToJSON)
    defineMethod(prototype, "toLocaleString", 0, context, Self.plainYearMonthToLocaleString)
    defineMethod(prototype, "toPlainDate", 1, context, Self.plainYearMonthToPlainDate)
    defineMethod(prototype, "toString", 0, context, Self.plainYearMonthToString)
    defineMethod(prototype, "until", 1, context, Self.plainYearMonthUntil)
    defineMethod(prototype, "valueOf", 0, context) { runtime, _ throws(JSThrow) in
      throw runtime.makeError(
        .typeError, "Temporal.PlainYearMonth cannot be converted to a primitive; use compare")
    }
    defineMethod(prototype, "with", 1, context, Self.plainYearMonthWith)
    defineToStringTag(prototype, "Temporal.PlainYearMonth")
  }

  /// Temporal.PlainYearMonth ( isoYear, isoMonth [ , calendar [ ,
  /// referenceISODay ] ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plainyearmonth>
  static func plainYearMonthConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Temporal.PlainYearMonth requires 'new'")
    }
    let year = try runtime.toIntegerWithTruncation(runtime.argument(call, 0))
    let month = try runtime.toIntegerWithTruncation(runtime.argument(call, 1))
    let calendar = try runtime.requireCalendarArgument(runtime.argument(call, 2))
    let referenceDay = runtime.argument(call, 3)
    let day = referenceDay.isUndefined ? 1 : try runtime.toIntegerWithTruncation(referenceDay)
    let date = ISODate(
      year: clampedInteger(year), month: clampedInteger(month), day: clampedInteger(day))
    guard date.isValid else { throw runtime.makeError(.rangeError, "The date is invalid") }
    let prototype = try runtime.prototype(from: call.newTarget) {
      $0[.temporalPlainYearMonthPrototype]
    }
    return .object(try runtime.makePlainYearMonth(date, calendar: calendar, prototype: prototype))
  }

  /// A constructor's calendar argument: undefined, for the ISO 8601
  /// calendar, or a string naming a calendar.
  mutating func requireCalendarArgument(_ calendar: JSValue) throws(JSThrow) -> String {
    guard !calendar.isUndefined else { return "iso8601" }
    guard let string = calendar.string else {
      throw makeError(.typeError, "The calendar must be a string")
    }
    return try canonicalizeCalendar(heap.repairedSwiftString(of: string))
  }

  /// CreateTemporalYearMonth: a RangeError unless the month is within the
  /// limits.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-createtemporalyearmonth>
  mutating func makePlainYearMonth(
    _ date: ISODate, calendar: String = "iso8601", prototype: JSObject? = nil
  ) throws(JSThrow) -> JSObject {
    guard date.isYearMonthWithinLimits else {
      throw makeError(.rangeError, "The year and month are out of range")
    }
    return makeObject(
      prototype: prototype ?? currentRealm[.temporalPlainYearMonthPrototype],
      slots: .temporalPlainYearMonth,
      values: [date.year, date.month, date.day].map { .number(Double($0)) }
        + [stringValue(calendar.utf16)])
  }

  /// RequireInternalSlot(yearMonth, [[InitializedTemporalYearMonth]]):
  /// its date.
  mutating func thisPlainYearMonth(_ call: HostCall, _ method: String) throws(JSThrow)
    -> ISODate
  {
    guard let date = isoDate(of: call.this, .temporalPlainYearMonth) else {
      throw makeError(
        .typeError,
        "Temporal.PlainYearMonth.prototype.\(method) called on an incompatible receiver")
    }
    return date
  }

  /// The ISO date in the year, month, and day slots of `kind` of `value`,
  /// or nil when it has none.
  func isoDate(of value: JSValue, _ kind: InternalSlotKind) -> ISODate? {
    guard let object = value.object, let slots = heap.internalSlots(of: object),
      slots.kind == kind.rawValue
    else { return nil }
    let fields = slots.values.map { Int($0.number ?? 0) }
    return ISODate(year: fields[0], month: fields[1], day: fields[2])
  }
}
