import JSHeap

/// Temporal.PlainTime's static methods and ToTemporalTime.
extension JSRuntime {
  /// Temporal.PlainTime.from ( item [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaintime.from>
  static func plainTimeFrom(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let time = try runtime.toTemporalTime(
      runtime.argument(call, 0), options: runtime.argument(call, 1))
    return .object(runtime.makePlainTime(time))
  }

  /// Temporal.PlainTime.compare ( one, two ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaintime.compare>
  static func plainTimeCompare(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let one = try runtime.toTemporalTime(runtime.argument(call, 0), options: .undefined)
    let two = try runtime.toTemporalTime(runtime.argument(call, 1), options: .undefined)
    let difference = one.nanosecondsSinceMidnight - two.nanosecondsSinceMidnight
    return .number(Double(difference.signum()))
  }

  /// ToTemporalTime ( item [ , options ] ): the time of a PlainTime,
  /// PlainDateTime, or ZonedDateTime, a property bag's regulated by the
  /// overflow option, or an ISO 8601 time string's.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-totemporaltime>
  mutating func toTemporalTime(_ item: JSValue, options: JSValue) throws(JSThrow) -> TimeRecord {
    let temporalTime =
      plainTime(of: item) ?? plainDateTime(of: item)?.time ?? zonedDateTime(of: item)?.dateTime.time
    if let time = temporalTime {
      _ = try overflowOption(temporalOptions(options))
      return time
    }
    if item.isObject {
      let fields = try temporalTimeRecord(item, completing: TimeRecord())
      let isConstrained = try overflowOption(temporalOptions(options))
      return try regulatedTime(fields, isConstrained: isConstrained)
    }
    guard let string = item.string else {
      throw makeError(.typeError, "\(display(item)) is not a PlainTime or a string")
    }
    let text = heap.repairedSwiftString(of: string)
    guard let time = ISODateTimeParse.time(text) else {
      throw makeError(.rangeError, "\(text) is not an ISO 8601 time string")
    }
    _ = try overflowOption(temporalOptions(options))
    return time
  }

  /// ToTemporalTimeRecord: the time fields an object gives, read in
  /// alphabetical order, each one it lacks taken from `base`; a TypeError
  /// when it gives none.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-totemporaltimerecord>
  mutating func temporalTimeRecord(_ item: JSValue, completing base: TimeRecord)
    throws(JSThrow) -> [Double]
  {
    guard let object = item.object else {
      throw makeError(.typeError, "A time-like value must be an object")
    }
    var fields = base.values.map(Double.init)
    var hasField = false
    let names = TimeRecord.fieldNames
    for index in names.indices.sorted(by: { names[$0] < names[$1] }) {
      let value = try get(object, heap.propertyKey(names[index]), receiver: item)
      guard !value.isUndefined else { continue }
      fields[index] = try toIntegerWithTruncation(value)
      hasField = true
    }
    guard hasField else {
      throw makeError(.typeError, "A time-like object must have at least one time field")
    }
    return fields
  }

  /// RegulateTime: the fields clamped to their ranges, or a RangeError
  /// for one outside it when the overflow is "reject".
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-regulatetime>
  mutating func regulatedTime(_ fields: [Double], isConstrained: Bool) throws(JSThrow)
    -> TimeRecord
  {
    if isConstrained { return TimeRecord.constrained(fields) }
    guard TimeRecord.isValid(fields) else {
      throw makeError(.rangeError, "The time is out of range")
    }
    return TimeRecord(values: fields.map { Int($0) })
  }

  /// GetTemporalOverflowOption: true for "constrain", the default, and
  /// false for "reject".
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-gettemporaloverflowoption>
  mutating func overflowOption(_ options: JSObject?) throws(JSThrow) -> Bool {
    let overflow = try temporalStringOption(
      options, "overflow", allowed: ["constrain", "reject"])
    return overflow != "reject"
  }
}
