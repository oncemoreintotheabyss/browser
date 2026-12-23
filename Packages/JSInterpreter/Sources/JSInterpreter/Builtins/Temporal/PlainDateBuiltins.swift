import JSHeap

/// Temporal.PlainDate: a calendar date with no time or time zone, in the
/// ISO 8601 calendar.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-plaindate-objects>
extension JSRuntime {
  mutating func installPlainDateBuiltins(_ context: inout RealmContext, on temporal: JSObject) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.temporalPlainDatePrototype] = prototype
    let constructor = defineConstructor(
      "PlainDate", 3, prototype: prototype, context, on: temporal, Self.plainDateConstructor)
    defineMethod(constructor, "compare", 2, context, Self.plainDateCompare)
    defineMethod(constructor, "from", 1, context, Self.plainDateFrom)
    installPlainDateGetters(context, on: prototype)
    defineMethod(prototype, "add", 1, context, Self.plainDateAdd)
    defineMethod(prototype, "equals", 1, context, Self.plainDateEquals)
    defineMethod(prototype, "since", 1, context, Self.plainDateSince)
    defineMethod(prototype, "subtract", 1, context, Self.plainDateSubtract)
    defineMethod(prototype, "toJSON", 0, context, Self.plainDateToJSON)
    defineMethod(prototype, "toLocaleString", 0, context, Self.plainDateToLocaleString)
    defineMethod(prototype, "toPlainDateTime", 0, context, Self.plainDateToPlainDateTime)
    defineMethod(prototype, "toPlainMonthDay", 0, context, Self.plainDateToPlainMonthDay)
    defineMethod(prototype, "toPlainYearMonth", 0, context, Self.plainDateToPlainYearMonth)
    defineMethod(prototype, "toString", 0, context, Self.plainDateToString)
    defineMethod(prototype, "toZonedDateTime", 1, context, Self.plainDateToZonedDateTime)
    defineMethod(prototype, "until", 1, context, Self.plainDateUntil)
    defineMethod(prototype, "valueOf", 0, context) { runtime, _ throws(JSThrow) in
      throw runtime.makeError(
        .typeError, "Temporal.PlainDate cannot be converted to a primitive; use compare")
    }
    defineMethod(prototype, "with", 1, context, Self.plainDateWith)
    defineMethod(prototype, "withCalendar", 1, context, Self.plainDateWithCalendar)
    defineToStringTag(prototype, "Temporal.PlainDate")
  }

  /// Temporal.PlainDate ( isoYear, isoMonth, isoDay [ , calendar ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindate>
  static func plainDateConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Temporal.PlainDate requires 'new'")
    }
    let year = try runtime.toIntegerWithTruncation(runtime.argument(call, 0))
    let month = try runtime.toIntegerWithTruncation(runtime.argument(call, 1))
    let day = try runtime.toIntegerWithTruncation(runtime.argument(call, 2))
    let calendar = runtime.argument(call, 3)
    if !calendar.isUndefined {
      guard let string = calendar.string else {
        throw runtime.makeError(.typeError, "The calendar must be a string")
      }
      _ = try runtime.canonicalizeCalendar(runtime.heap.repairedSwiftString(of: string))
    }
    let date = ISODate(
      year: clampedInteger(year), month: clampedInteger(month), day: clampedInteger(day))
    guard date.isValid else { throw runtime.makeError(.rangeError, "The date is invalid") }
    let prototype = try runtime.prototype(from: call.newTarget) {
      $0[.temporalPlainDatePrototype]
    }
    return .object(try runtime.makePlainDate(date, prototype: prototype))
  }

  /// CreateTemporalDate: a RangeError unless the date is within the
  /// limits.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-createtemporaldate>
  mutating func makePlainDate(_ date: ISODate, prototype: JSObject? = nil) throws(JSThrow)
    -> JSObject
  {
    guard date.isWithinLimits else { throw makeError(.rangeError, "The date is out of range") }
    return makeObject(
      prototype: prototype ?? currentRealm[.temporalPlainDatePrototype],
      slots: .temporalPlainDate,
      values: [date.year, date.month, date.day].map { .number(Double($0)) })
  }

  /// RequireInternalSlot(temporalDate, [[InitializedTemporalDate]]): its
  /// date.
  mutating func thisPlainDate(_ call: HostCall, _ method: String) throws(JSThrow) -> ISODate {
    guard let date = plainDate(of: call.this) else {
      throw makeError(
        .typeError, "Temporal.PlainDate.prototype.\(method) called on an incompatible receiver")
    }
    return date
  }

  /// The date of a Temporal.PlainDate, or nil for anything else.
  func plainDate(of value: JSValue) -> ISODate? {
    guard let object = value.object, let slots = heap.internalSlots(of: object),
      slots.kind == InternalSlotKind.temporalPlainDate.rawValue
    else { return nil }
    let fields = slots.values.map { Int($0.number ?? 0) }
    return ISODate(year: fields[0], month: fields[1], day: fields[2])
  }
}
