import JSHeap

/// The Temporal namespace object, which holds the Temporal constructors.
///
/// Temporal section 1: <https://tc39.es/proposal-temporal/#sec-temporal-objects>
extension JSRuntime {
  mutating func installTemporalBuiltins(_ context: inout RealmContext) {
    let temporal = heap.makeObject(prototype: context.realm.objectPrototype)
    defineBuiltinProperty(
      context.realm.globalObject, heap.propertyKey("Temporal"), .object(temporal))
    defineToStringTag(temporal, "Temporal")
    installDurationBuiltins(&context, on: temporal)
    installInstantBuiltins(&context, on: temporal)
    installNowBuiltins(&context, on: temporal)
    installPlainDateBuiltins(&context, on: temporal)
    installPlainDateTimeBuiltins(&context, on: temporal)
    installPlainMonthDayBuiltins(&context, on: temporal)
    installPlainTimeBuiltins(&context, on: temporal)
    installPlainYearMonthBuiltins(&context, on: temporal)
    installZonedDateTimeBuiltins(&context, on: temporal)
    installDateToTemporalInstant(&context)
  }

  /// ToIntegerIfIntegral: ToNumber, then a RangeError unless the number is
  /// an integer; never negative zero.
  ///
  /// Temporal section 13.40: <https://tc39.es/proposal-temporal/#sec-tointegerifintegral>
  mutating func toIntegerIfIntegral(_ value: JSValue) throws(JSThrow) -> Double {
    let number = try toNumber(value)
    guard number.isFinite, number.rounded(.towardZero) == number else {
      throw makeError(.rangeError, "\(display(value)) is not an integer")
    }
    return number + 0
  }

  /// ToIntegerWithTruncation: ToNumber, then a RangeError for NaN or an
  /// infinity, and the integer part otherwise; never negative zero.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-tointegerwithtruncation>
  mutating func toIntegerWithTruncation(_ value: JSValue) throws(JSThrow) -> Double {
    let number = try toNumber(value)
    guard number.isFinite else {
      throw makeError(.rangeError, "\(display(value)) is not a finite number")
    }
    return number.rounded(.towardZero) + 0
  }
}
