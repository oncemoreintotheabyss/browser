import JSHeap

/// Temporal.Instant's static methods and ToTemporalInstant.
extension JSRuntime {
  /// Temporal.Instant.from ( item ).
  ///
  /// Temporal section 8.2.2: <https://tc39.es/proposal-temporal/#sec-temporal.instant.from>
  static func instantFrom(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .object(try runtime.makeInstant(try runtime.toTemporalInstant(runtime.argument(call, 0))))
  }

  /// Temporal.Instant.fromEpochMilliseconds ( epochMilliseconds ).
  ///
  /// Temporal section 8.2.3: <https://tc39.es/proposal-temporal/#sec-temporal.instant.fromepochmilliseconds>
  static func instantFromEpochMilliseconds(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let milliseconds = try runtime.toNumber(runtime.argument(call, 0))
    guard milliseconds.isFinite, milliseconds.rounded(.towardZero) == milliseconds else {
      throw runtime.makeError(.rangeError, "The epoch milliseconds must be an integer")
    }
    guard abs(milliseconds) <= 8.64e15 else {
      throw runtime.makeError(.rangeError, "The epoch milliseconds are out of range")
    }
    return .object(try runtime.makeInstant(Int128(milliseconds) * 1_000_000))
  }

  /// Temporal.Instant.fromEpochNanoseconds ( epochNanoseconds ).
  ///
  /// Temporal section 8.2.4: <https://tc39.es/proposal-temporal/#sec-temporal.instant.fromepochnanoseconds>
  static func instantFromEpochNanoseconds(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let value = try runtime.toBigInt(runtime.argument(call, 0))
    guard let nanoseconds = EpochNanoseconds.exactly(value) else {
      throw runtime.makeError(.rangeError, "The epoch nanoseconds are out of range")
    }
    return .object(try runtime.makeInstant(nanoseconds))
  }

  /// Temporal.Instant.compare ( one, two ).
  ///
  /// Temporal section 8.2.5: <https://tc39.es/proposal-temporal/#sec-temporal.instant.compare>
  static func instantCompare(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let one = try runtime.toTemporalInstant(runtime.argument(call, 0))
    let two = try runtime.toTemporalInstant(runtime.argument(call, 1))
    return .number(one < two ? -1 : one > two ? 1 : 0)
  }

  /// ToTemporalInstant: an Instant's epoch nanoseconds; strings are not
  /// parsed yet.
  ///
  /// Temporal section 8.5.3: <https://tc39.es/proposal-temporal/#sec-temporal-totemporalinstant>
  mutating func toTemporalInstant(_ item: JSValue) throws(JSThrow) -> Int128 {
    if let nanoseconds = instantNanoseconds(of: item) { return nanoseconds }
    let primitive = item.isObject ? try toPrimitive(item, preferring: .string) : item
    guard primitive.string != nil else {
      throw makeError(.typeError, "\(display(primitive)) is not an Instant or a string")
    }
    throw makeError(.error, "Temporal.Instant strings are not supported yet")
  }
}
