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

  /// ToTemporalInstant: an Instant's epoch nanoseconds, or those of an
  /// ISO 8601 instant string.
  ///
  /// Temporal section 8.5.3: <https://tc39.es/proposal-temporal/#sec-temporal-totemporalinstant>
  mutating func toTemporalInstant(_ item: JSValue) throws(JSThrow) -> Int128 {
    if let nanoseconds = instantNanoseconds(of: item) ?? zonedDateTime(of: item)?.epochNanoseconds {
      return nanoseconds
    }
    let primitive = item.isObject ? try toPrimitive(item, preferring: .string) : item
    guard let string = primitive.string else {
      throw makeError(.typeError, "\(display(primitive)) is not an Instant or a string")
    }
    let text = heap.repairedSwiftString(of: string)
    guard let parsed = ISODateTimeParse.parse(text, as: .instant) else {
      throw makeError(.rangeError, "\(text) is not an ISO 8601 instant string")
    }
    guard let nanoseconds = parsed.instantNanoseconds else {
      throw makeError(.rangeError, "\(text) is outside the range of instants")
    }
    return nanoseconds
  }
}

extension ISODateTimeParse {
  /// The exact time an instant string names: its date and time less its
  /// UTC offset, or nil outside the range of instants (the steps of
  /// ToTemporalInstant after parsing).
  var instantNanoseconds: Int128? {
    // Past this year every instant is out of range, offset or not, and
    // ISODateToEpochDays need not be asked.
    guard abs(date.year) <= 275_761 else { return nil }
    let day = TemporalUnit.day.nanoseconds
    let local = Int128(date.epochDays) * day + (time?.nanosecondsSinceMidnight ?? 0)
    let nanoseconds = local - (offset?.nanoseconds ?? 0)
    return EpochNanoseconds.isValid(nanoseconds) ? nanoseconds : nil
  }
}
