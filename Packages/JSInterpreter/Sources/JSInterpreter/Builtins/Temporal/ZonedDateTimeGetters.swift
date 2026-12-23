import JSHeap

/// Temporal.ZonedDateTime.prototype's accessors.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-properties-of-the-temporal-zoneddatetime-prototype-object>
extension JSRuntime {
  mutating func installZonedDateTimeGetters(_ context: RealmContext, on prototype: JSObject) {
    installCalendarGetters(context, on: prototype) { runtime, call, name throws(JSThrow) in
      try runtime.thisZonedDateTime(call, name).dateTime.date
    }
    for (index, name) in TimeRecord.fieldNames.enumerated() {
      defineGetter(prototype, key: heap.propertyKey(name), name: name, context) {
        runtime, call throws(JSThrow) in
        .number(Double(try runtime.thisZonedDateTime(call, name).dateTime.time.values[index]))
      }
    }
    let others: [(String, (inout JSRuntime, ZonedDateTime) throws(JSThrow) -> JSValue)] = [
      (
        "epochMilliseconds",
        { _, zoned in
          .number(Double(Self.floorDivide(zoned.epochNanoseconds, 1_000_000)))
        }
      ),
      (
        "epochNanoseconds",
        { runtime, zoned in
          .bigInt(runtime.heap.makeBigInt(EpochNanoseconds.bigInteger(zoned.epochNanoseconds)))
        }
      ),
      ("hoursInDay", { runtime, zoned throws(JSThrow) in try runtime.hoursInDay(zoned) }),
      (
        "offset",
        { runtime, zoned in
          runtime.stringValue(TemporalTimeZone.formatOffset(zoned.offsetNanoseconds).utf16)
        }
      ),
      ("offsetNanoseconds", { _, zoned in .number(Double(zoned.offsetNanoseconds)) }),
      ("timeZoneId", { runtime, zoned in runtime.stringValue(zoned.timeZone.identifier.utf16) }),
    ]
    for (name, value) in others {
      defineGetter(prototype, key: heap.propertyKey(name), name: name, context) {
        runtime, call throws(JSThrow) in
        try value(&runtime, try runtime.thisZonedDateTime(call, name))
      }
    }
  }

  /// GetHoursInDay: the hours from the start of the day to the start of
  /// the next, in the time zone.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-gethoursinday>
  private mutating func hoursInDay(_ zoned: ZonedDateTime) throws(JSThrow) -> JSValue {
    let today = zoned.dateTime.date
    let tomorrow = ISODate(epochDays: today.epochDays + 1)
    guard let start = zoned.timeZone.startOfDay(today),
      let end = zoned.timeZone.startOfDay(tomorrow)
    else { throw makeError(.rangeError, "The day is out of range") }
    return .number(Self.quotient(end - start, TemporalUnit.hour.nanoseconds))
  }
}
