import JSHeap
import JSNumerics

/// Temporal.Instant: an exact time, nanoseconds since the epoch.
///
/// Temporal section 8: <https://tc39.es/proposal-temporal/#sec-temporal-instant-objects>
extension JSRuntime {
  mutating func installInstantBuiltins(_ context: inout RealmContext, on temporal: JSObject) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.temporalInstantPrototype] = prototype
    let constructor = defineConstructor(
      "Instant", 1, prototype: prototype, context, on: temporal, Self.instantConstructor)
    defineMethod(constructor, "compare", 2, context, Self.instantCompare)
    defineMethod(constructor, "from", 1, context, Self.instantFrom)
    defineMethod(
      constructor, "fromEpochMilliseconds", 1, context, Self.instantFromEpochMilliseconds)
    defineMethod(constructor, "fromEpochNanoseconds", 1, context, Self.instantFromEpochNanoseconds)
    defineGetter(
      prototype, key: heap.propertyKey("epochMilliseconds"), name: "epochMilliseconds", context
    ) { runtime, call throws(JSThrow) in
      let nanoseconds = try runtime.thisInstant(call, "epochMilliseconds")
      return .number(Double(Self.floorDivide(nanoseconds, 1_000_000)))
    }
    defineGetter(
      prototype, key: heap.propertyKey("epochNanoseconds"), name: "epochNanoseconds", context
    ) { runtime, call throws(JSThrow) in
      let nanoseconds = try runtime.thisInstant(call, "epochNanoseconds")
      return .bigInt(runtime.heap.makeBigInt(EpochNanoseconds.bigInteger(nanoseconds)))
    }
    defineMethod(prototype, "add", 1, context, Self.instantAdd)
    defineMethod(prototype, "equals", 1, context, Self.instantEquals)
    defineMethod(prototype, "round", 1, context, Self.instantRound)
    defineMethod(prototype, "since", 1, context, Self.instantSince)
    defineMethod(prototype, "subtract", 1, context, Self.instantSubtract)
    defineMethod(prototype, "toJSON", 0, context, Self.instantToJSON)
    defineMethod(prototype, "toLocaleString", 0, context, Self.instantToLocaleString)
    defineMethod(prototype, "toString", 0, context, Self.instantToString)
    defineMethod(prototype, "toZonedDateTimeISO", 1, context, Self.instantToZonedDateTimeISO)
    defineMethod(prototype, "until", 1, context, Self.instantUntil)
    defineMethod(prototype, "valueOf", 0, context) { runtime, _ throws(JSThrow) in
      throw runtime.makeError(
        .typeError, "Temporal.Instant cannot be converted to a primitive; use compare")
    }
    defineToStringTag(prototype, "Temporal.Instant")
  }

  /// Temporal.Instant ( epochNanoseconds ).
  ///
  /// Temporal section 8.1.1: <https://tc39.es/proposal-temporal/#sec-temporal.instant>
  static func instantConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Temporal.Instant requires 'new'")
    }
    let value = try runtime.toBigInt(runtime.argument(call, 0))
    guard let nanoseconds = EpochNanoseconds.exactly(value) else {
      throw runtime.makeError(.rangeError, "The epoch nanoseconds are out of range")
    }
    let prototype = try runtime.prototype(from: call.newTarget) {
      $0[.temporalInstantPrototype]
    }
    return .object(try runtime.makeInstant(nanoseconds, prototype: prototype))
  }

  /// CreateTemporalInstant: a RangeError unless the time is valid.
  ///
  /// Temporal section 8.5.2: <https://tc39.es/proposal-temporal/#sec-temporal-createtemporalinstant>
  mutating func makeInstant(_ nanoseconds: Int128, prototype: JSObject? = nil) throws(JSThrow)
    -> JSObject
  {
    guard EpochNanoseconds.isValid(nanoseconds) else {
      throw makeError(.rangeError, "The epoch nanoseconds are out of range")
    }
    let bigInt = heap.makeBigInt(EpochNanoseconds.bigInteger(nanoseconds))
    return makeObject(
      prototype: prototype ?? currentRealm[.temporalInstantPrototype], slots: .temporalInstant,
      values: [.bigInt(bigInt)])
  }

  /// RequireInternalSlot(instant, [[InitializedTemporalInstant]]): its
  /// epoch nanoseconds.
  mutating func thisInstant(_ call: HostCall, _ method: String) throws(JSThrow) -> Int128 {
    guard let nanoseconds = instantNanoseconds(of: call.this) else {
      throw makeError(
        .typeError, "Temporal.Instant.prototype.\(method) called on an incompatible receiver")
    }
    return nanoseconds
  }

  /// The epoch nanoseconds of a Temporal.Instant, or nil for anything else.
  func instantNanoseconds(of value: JSValue) -> Int128? {
    guard let bigInt = slotValue(of: value, .temporalInstant)?.bigInt else { return nil }
    return EpochNanoseconds.exactly(heap.value(of: bigInt))
  }

  /// Temporal.Instant.prototype.equals ( other ).
  ///
  /// Temporal section 8.3.10: <https://tc39.es/proposal-temporal/#sec-temporal.instant.prototype.equals>
  static func instantEquals(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let nanoseconds = try runtime.thisInstant(call, "equals")
    let other = try runtime.toTemporalInstant(runtime.argument(call, 0))
    return .boolean(nanoseconds == other)
  }

  /// Integer division rounding toward negative infinity.
  static func floorDivide(_ dividend: Int128, _ divisor: Int128) -> Int128 {
    let quotient = dividend / divisor
    return dividend % divisor < 0 ? quotient - 1 : quotient
  }
}
