import JSHeap

/// Temporal.PlainTime: a wall-clock time with no date or time zone.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-plaintime-objects>
extension JSRuntime {
  mutating func installPlainTimeBuiltins(_ context: inout RealmContext, on temporal: JSObject) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.temporalPlainTimePrototype] = prototype
    let constructor = defineConstructor(
      "PlainTime", 0, prototype: prototype, context, on: temporal, Self.plainTimeConstructor)
    defineMethod(constructor, "compare", 2, context, Self.plainTimeCompare)
    defineMethod(constructor, "from", 1, context, Self.plainTimeFrom)
    for (index, name) in TimeRecord.fieldNames.enumerated() {
      defineGetter(prototype, key: heap.propertyKey(name), name: name, context) {
        runtime, call throws(JSThrow) in
        .number(Double(try runtime.thisPlainTime(call, name).values[index]))
      }
    }
    defineMethod(prototype, "add", 1, context, Self.plainTimeAdd)
    defineMethod(prototype, "equals", 1, context, Self.plainTimeEquals)
    defineMethod(prototype, "round", 1, context, Self.plainTimeRound)
    defineMethod(prototype, "since", 1, context, Self.plainTimeSince)
    defineMethod(prototype, "subtract", 1, context, Self.plainTimeSubtract)
    defineMethod(prototype, "toJSON", 0, context, Self.plainTimeToJSON)
    defineMethod(prototype, "toLocaleString", 0, context, Self.plainTimeToLocaleString)
    defineMethod(prototype, "toString", 0, context, Self.plainTimeToString)
    defineMethod(prototype, "until", 1, context, Self.plainTimeUntil)
    defineMethod(prototype, "valueOf", 0, context) { runtime, _ throws(JSThrow) in
      throw runtime.makeError(
        .typeError, "Temporal.PlainTime cannot be converted to a primitive; use compare")
    }
    defineMethod(prototype, "with", 1, context, Self.plainTimeWith)
    defineToStringTag(prototype, "Temporal.PlainTime")
  }

  /// Temporal.PlainTime ( [ hour [ , minute [ , second [ , millisecond [
  /// , microsecond [ , nanosecond ] ] ] ] ] ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaintime>
  static func plainTimeConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Temporal.PlainTime requires 'new'")
    }
    var fields: [Double] = []
    for index in TimeRecord.fieldNames.indices {
      let value = runtime.argument(call, index)
      fields.append(value.isUndefined ? 0 : try runtime.toIntegerWithTruncation(value))
    }
    guard TimeRecord.isValid(fields) else {
      throw runtime.makeError(.rangeError, "The time is out of range")
    }
    let prototype = try runtime.prototype(from: call.newTarget) {
      $0[.temporalPlainTimePrototype]
    }
    let time = TimeRecord(values: fields.map { Int($0) })
    return .object(runtime.makePlainTime(time, prototype: prototype))
  }

  /// CreateTemporalTime, for a valid time.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-createtemporaltime>
  mutating func makePlainTime(_ time: TimeRecord, prototype: JSObject? = nil) -> JSObject {
    makeObject(
      prototype: prototype ?? currentRealm[.temporalPlainTimePrototype],
      slots: .temporalPlainTime, values: time.values.map { .number(Double($0)) })
  }

  /// RequireInternalSlot(temporalTime, [[InitializedTemporalTime]]): its
  /// time.
  mutating func thisPlainTime(_ call: HostCall, _ method: String) throws(JSThrow) -> TimeRecord {
    guard let time = plainTime(of: call.this) else {
      throw makeError(
        .typeError, "Temporal.PlainTime.prototype.\(method) called on an incompatible receiver")
    }
    return time
  }

  /// The time of a Temporal.PlainTime, or nil for anything else.
  func plainTime(of value: JSValue) -> TimeRecord? {
    guard let object = value.object, let slots = heap.internalSlots(of: object),
      slots.kind == InternalSlotKind.temporalPlainTime.rawValue
    else { return nil }
    return TimeRecord(values: slots.values.map { Int($0.number ?? 0) })
  }

  /// Temporal.PlainTime.prototype.equals ( other ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaintime.prototype.equals>
  static func plainTimeEquals(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let time = try runtime.thisPlainTime(call, "equals")
    let other = try runtime.toTemporalTime(runtime.argument(call, 0), options: .undefined)
    return .boolean(time == other)
  }
}
