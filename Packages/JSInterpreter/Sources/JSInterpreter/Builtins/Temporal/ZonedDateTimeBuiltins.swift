import JSHeap

/// Temporal.ZonedDateTime: an exact time in a time zone, in the ISO 8601
/// calendar.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-zoneddatetime-objects>
extension JSRuntime {
  mutating func installZonedDateTimeBuiltins(
    _ context: inout RealmContext, on temporal: JSObject
  ) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.temporalZonedDateTimePrototype] = prototype
    let constructor = defineConstructor(
      "ZonedDateTime", 2, prototype: prototype, context, on: temporal,
      Self.zonedDateTimeConstructor)
    defineMethod(constructor, "compare", 2, context, Self.zonedDateTimeCompare)
    defineMethod(constructor, "from", 1, context, Self.zonedDateTimeFrom)
    installZonedDateTimeGetters(context, on: prototype)
    installZonedDateTimeMethods(context, on: prototype)
    defineMethod(prototype, "valueOf", 0, context) { runtime, _ throws(JSThrow) in
      throw runtime.makeError(
        .typeError, "Temporal.ZonedDateTime cannot be converted to a primitive; use compare")
    }
    defineToStringTag(prototype, "Temporal.ZonedDateTime")
  }

  /// Temporal.ZonedDateTime ( epochNanoseconds, timeZone [ , calendar ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime>
  static func zonedDateTimeConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Temporal.ZonedDateTime requires 'new'")
    }
    let value = try runtime.toBigInt(runtime.argument(call, 0))
    guard let nanoseconds = EpochNanoseconds.exactly(value),
      EpochNanoseconds.isValid(nanoseconds)
    else { throw runtime.makeError(.rangeError, "The epoch nanoseconds are out of range") }
    guard let string = runtime.argument(call, 1).string else {
      throw runtime.makeError(.typeError, "The time zone must be a string")
    }
    let identifier = runtime.heap.repairedSwiftString(of: string)
    guard let timeZone = TemporalTimeZone(identifier: identifier) else {
      throw runtime.makeError(.rangeError, "\(identifier) is not an available time zone")
    }
    let calendar = try runtime.requireCalendarArgument(runtime.argument(call, 2))
    let prototype = try runtime.prototype(from: call.newTarget) {
      $0[.temporalZonedDateTimePrototype]
    }
    let zoned = ZonedDateTime(
      epochNanoseconds: nanoseconds, timeZone: timeZone, calendar: calendar)
    return .object(try runtime.makeZonedDateTime(zoned, prototype: prototype))
  }

  /// CreateTemporalZonedDateTime: a RangeError unless the exact time is
  /// valid.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-createtemporalzoneddatetime>
  mutating func makeZonedDateTime(_ zoned: ZonedDateTime, prototype: JSObject? = nil)
    throws(JSThrow) -> JSObject
  {
    guard EpochNanoseconds.isValid(zoned.epochNanoseconds) else {
      throw makeError(.rangeError, "The epoch nanoseconds are out of range")
    }
    let bigInt = heap.makeBigInt(EpochNanoseconds.bigInteger(zoned.epochNanoseconds))
    return makeObject(
      prototype: prototype ?? currentRealm[.temporalZonedDateTimePrototype],
      slots: .temporalZonedDateTime,
      values: [
        .bigInt(bigInt), stringValue(zoned.timeZone.identifier.utf16),
        stringValue(zoned.calendar.utf16),
      ])
  }

  /// RequireInternalSlot(zonedDateTime, [[InitializedTemporalZonedDateTime]]).
  mutating func thisZonedDateTime(_ call: HostCall, _ method: String) throws(JSThrow)
    -> ZonedDateTime
  {
    guard let zoned = zonedDateTime(of: call.this) else {
      throw makeError(
        .typeError,
        "Temporal.ZonedDateTime.prototype.\(method) called on an incompatible receiver")
    }
    return zoned
  }

  /// The exact time and time zone of a Temporal.ZonedDateTime, or nil
  /// for anything else.
  func zonedDateTime(of value: JSValue) -> ZonedDateTime? {
    guard let object = value.object, let slots = heap.internalSlots(of: object),
      slots.kind == InternalSlotKind.temporalZonedDateTime.rawValue,
      let bigInt = slots.values[0].bigInt,
      let nanoseconds = EpochNanoseconds.exactly(heap.value(of: bigInt)),
      let identifier = slots.values[1].string,
      let timeZone = TemporalTimeZone(identifier: heap.repairedSwiftString(of: identifier)),
      let calendar = slots.values[2].string
    else { return nil }
    return ZonedDateTime(
      epochNanoseconds: nanoseconds, timeZone: timeZone,
      calendar: heap.repairedSwiftString(of: calendar))
  }
}
