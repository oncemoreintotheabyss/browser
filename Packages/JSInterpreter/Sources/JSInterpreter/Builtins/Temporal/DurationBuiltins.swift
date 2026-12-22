import JSHeap

/// Temporal.Duration: the constructor, its fields, and what needs no
/// calendar or rounding.
///
/// Temporal section 7: <https://tc39.es/proposal-temporal/#sec-temporal-duration-objects>
extension JSRuntime {
  mutating func installDurationBuiltins(_ context: inout RealmContext, on temporal: JSObject) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.temporalDurationPrototype] = prototype
    let constructor = defineConstructor(
      "Duration", 0, prototype: prototype, context, on: temporal, Self.durationConstructor)
    defineMethod(constructor, "compare", 2, context, Self.durationCompare)
    defineMethod(constructor, "from", 1, context, Self.durationFrom)
    for (index, name) in DurationRecord.fieldNames.enumerated() {
      defineGetter(prototype, key: heap.propertyKey(name), name: name, context) {
        runtime, call throws(JSThrow) in
        .number(try runtime.thisDuration(call, name).values[index])
      }
    }
    defineGetter(prototype, key: heap.propertyKey("sign"), name: "sign", context) {
      runtime, call throws(JSThrow) in
      .number(Double(try runtime.thisDuration(call, "sign").sign))
    }
    defineGetter(prototype, key: heap.propertyKey("blank"), name: "blank", context) {
      runtime, call throws(JSThrow) in
      .boolean(try runtime.thisDuration(call, "blank").sign == 0)
    }
    defineMethod(prototype, "abs", 0, context, Self.durationAbs)
    defineMethod(prototype, "add", 1, context, Self.durationAdd)
    defineMethod(prototype, "negated", 0, context, Self.durationNegated)
    defineMethod(prototype, "round", 1, context, Self.durationRound)
    defineMethod(prototype, "subtract", 1, context, Self.durationSubtract)
    defineMethod(prototype, "toJSON", 0, context, Self.durationToJSON)
    defineMethod(prototype, "toLocaleString", 0, context, Self.durationToLocaleString)
    defineMethod(prototype, "toString", 0, context, Self.durationToString)
    defineMethod(prototype, "total", 1, context, Self.durationTotal)
    defineMethod(prototype, "valueOf", 0, context, Self.durationValueOf)
    defineMethod(prototype, "with", 1, context, Self.durationWith)
    defineToStringTag(prototype, "Temporal.Duration")
  }

  /// Temporal.Duration ( [ years [ , months [ , weeks [ , days [ , hours [
  /// , minutes [ , seconds [ , milliseconds [ , microseconds [ ,
  /// nanoseconds ] ] ] ] ] ] ] ] ] ] ).
  ///
  /// Temporal section 7.1.1: <https://tc39.es/proposal-temporal/#sec-temporal.duration>
  static func durationConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Temporal.Duration requires 'new'")
    }
    var record = DurationRecord()
    for index in DurationRecord.fieldNames.indices {
      let argument = runtime.argument(call, index)
      if !argument.isUndefined { record.values[index] = try runtime.toIntegerIfIntegral(argument) }
    }
    let prototype = try runtime.prototype(from: call.newTarget) {
      $0[.temporalDurationPrototype]
    }
    return .object(try runtime.makeDuration(record, prototype: prototype))
  }

  /// CreateTemporalDuration: a RangeError unless the record is valid.
  ///
  /// Temporal section 7.5.19: <https://tc39.es/proposal-temporal/#sec-temporal-createtemporalduration>
  mutating func makeDuration(_ record: DurationRecord, prototype: JSObject? = nil)
    throws(JSThrow) -> JSObject
  {
    guard record.isValid else { throw makeError(.rangeError, "The duration is out of range") }
    return makeObject(
      prototype: prototype ?? currentRealm[.temporalDurationPrototype], slots: .temporalDuration,
      values: record.values.map { .number($0) })
  }

  /// RequireInternalSlot(duration, [[InitializedTemporalDuration]]): its
  /// fields.
  mutating func thisDuration(_ call: HostCall, _ method: String) throws(JSThrow)
    -> DurationRecord
  {
    guard let record = durationRecord(of: call.this) else {
      throw makeError(
        .typeError, "Temporal.Duration.prototype.\(method) called on an incompatible receiver")
    }
    return record
  }

  /// The fields of a Temporal.Duration, or nil for anything else.
  func durationRecord(of value: JSValue) -> DurationRecord? {
    guard let object = value.object, let slots = heap.internalSlots(of: object),
      slots.kind == InternalSlotKind.temporalDuration.rawValue
    else { return nil }
    return DurationRecord(values: slots.values.map { $0.number ?? 0 })
  }

  /// Temporal.Duration.prototype.abs ( ).
  ///
  /// Temporal section 7.3.17: <https://tc39.es/proposal-temporal/#sec-temporal.duration.prototype.abs>
  static func durationAbs(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let record = try runtime.thisDuration(call, "abs")
    return .object(try runtime.makeDuration(DurationRecord(values: record.values.map { abs($0) })))
  }

  /// Temporal.Duration.prototype.negated ( ).
  ///
  /// Temporal section 7.3.16: <https://tc39.es/proposal-temporal/#sec-temporal.duration.prototype.negated>
  static func durationNegated(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    .object(try runtime.makeDuration(try runtime.thisDuration(call, "negated").negated))
  }

  /// Temporal.Duration.prototype.valueOf ( ): always a TypeError, so that
  /// durations are not compared with `<`.
  ///
  /// Temporal section 7.3.25: <https://tc39.es/proposal-temporal/#sec-temporal.duration.prototype.valueof>
  static func durationValueOf(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    throw runtime.makeError(
      .typeError, "Temporal.Duration cannot be converted to a primitive; use compare")
  }
}
