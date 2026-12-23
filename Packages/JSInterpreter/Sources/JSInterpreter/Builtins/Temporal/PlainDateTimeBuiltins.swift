import JSHeap

/// Temporal.PlainDateTime: a calendar date and a wall-clock time, with no
/// time zone, in the ISO 8601 calendar.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-plaindatetime-objects>
extension JSRuntime {
  mutating func installPlainDateTimeBuiltins(
    _ context: inout RealmContext, on temporal: JSObject
  ) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.temporalPlainDateTimePrototype] = prototype
    let constructor = defineConstructor(
      "PlainDateTime", 3, prototype: prototype, context, on: temporal,
      Self.plainDateTimeConstructor)
    defineMethod(constructor, "compare", 2, context, Self.plainDateTimeCompare)
    defineMethod(constructor, "from", 1, context, Self.plainDateTimeFrom)
    installPlainDateTimeGetters(context, on: prototype)
    defineMethod(prototype, "add", 1, context, Self.plainDateTimeAdd)
    defineMethod(prototype, "equals", 1, context, Self.plainDateTimeEquals)
    defineMethod(prototype, "round", 1, context, Self.plainDateTimeRound)
    defineMethod(prototype, "since", 1, context, Self.plainDateTimeSince)
    defineMethod(prototype, "subtract", 1, context, Self.plainDateTimeSubtract)
    defineMethod(prototype, "toJSON", 0, context, Self.plainDateTimeToJSON)
    defineMethod(prototype, "toLocaleString", 0, context, Self.plainDateTimeToLocaleString)
    defineMethod(prototype, "toPlainDate", 0, context, Self.plainDateTimeToPlainDate)
    defineMethod(prototype, "toPlainTime", 0, context, Self.plainDateTimeToPlainTime)
    defineMethod(prototype, "toString", 0, context, Self.plainDateTimeToString)
    defineMethod(prototype, "toZonedDateTime", 1, context, Self.plainDateTimeToZonedDateTime)
    defineMethod(prototype, "until", 1, context, Self.plainDateTimeUntil)
    defineMethod(prototype, "with", 1, context, Self.plainDateTimeWith)
    defineMethod(prototype, "withCalendar", 1, context, Self.plainDateTimeWithCalendar)
    defineMethod(prototype, "withPlainTime", 0, context, Self.plainDateTimeWithPlainTime)
    defineMethod(prototype, "valueOf", 0, context) { runtime, _ throws(JSThrow) in
      throw runtime.makeError(
        .typeError, "Temporal.PlainDateTime cannot be converted to a primitive; use compare")
    }
    defineToStringTag(prototype, "Temporal.PlainDateTime")
  }

  /// Temporal.PlainDateTime ( isoYear, isoMonth, isoDay [ , hour [ ,
  /// minute [ , second [ , millisecond [ , microsecond [ , nanosecond [ ,
  /// calendar ] ] ] ] ] ] ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaindatetime>
  static func plainDateTimeConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Temporal.PlainDateTime requires 'new'")
    }
    var fields: [Double] = []
    for index in 0..<9 {
      let value = runtime.argument(call, index)
      fields.append(
        index >= 3 && value.isUndefined ? 0 : try runtime.toIntegerWithTruncation(value))
    }
    let calendar = runtime.argument(call, 9)
    if !calendar.isUndefined {
      guard let string = calendar.string else {
        throw runtime.makeError(.typeError, "The calendar must be a string")
      }
      _ = try runtime.canonicalizeCalendar(runtime.heap.repairedSwiftString(of: string))
    }
    let date = ISODate(
      year: clampedInteger(fields[0]), month: clampedInteger(fields[1]),
      day: clampedInteger(fields[2]))
    let timeFields = Array(fields[3...])
    guard date.isValid, TimeRecord.isValid(timeFields) else {
      throw runtime.makeError(.rangeError, "The date or time is invalid")
    }
    let prototype = try runtime.prototype(from: call.newTarget) {
      $0[.temporalPlainDateTimePrototype]
    }
    let dateTime = ISODateTime(date: date, time: TimeRecord(values: timeFields.map { Int($0) }))
    return .object(try runtime.makePlainDateTime(dateTime, prototype: prototype))
  }

  /// CreateTemporalDateTime: a RangeError unless the date-time is within
  /// the limits.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-createtemporaldatetime>
  mutating func makePlainDateTime(_ dateTime: ISODateTime, prototype: JSObject? = nil)
    throws(JSThrow) -> JSObject
  {
    guard dateTime.isWithinLimits else {
      throw makeError(.rangeError, "The date-time is out of range")
    }
    let date = dateTime.date
    let values = [date.year, date.month, date.day] + dateTime.time.values
    return makeObject(
      prototype: prototype ?? currentRealm[.temporalPlainDateTimePrototype],
      slots: .temporalPlainDateTime, values: values.map { .number(Double($0)) })
  }

  /// RequireInternalSlot(dateTime, [[InitializedTemporalDateTime]]): its
  /// date and time.
  mutating func thisPlainDateTime(_ call: HostCall, _ method: String) throws(JSThrow)
    -> ISODateTime
  {
    guard let dateTime = plainDateTime(of: call.this) else {
      throw makeError(
        .typeError,
        "Temporal.PlainDateTime.prototype.\(method) called on an incompatible receiver")
    }
    return dateTime
  }

  /// The date and time of a Temporal.PlainDateTime, or nil for anything
  /// else.
  func plainDateTime(of value: JSValue) -> ISODateTime? {
    guard let object = value.object, let slots = heap.internalSlots(of: object),
      slots.kind == InternalSlotKind.temporalPlainDateTime.rawValue
    else { return nil }
    let fields = slots.values.map { Int($0.number ?? 0) }
    return ISODateTime(
      date: ISODate(year: fields[0], month: fields[1], day: fields[2]),
      time: TimeRecord(values: Array(fields[3...])))
  }
}
