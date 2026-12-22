import JSHeap

/// Temporal.Duration.from and Temporal.Duration.compare.
extension JSRuntime {
  /// Temporal.Duration.from ( item ).
  ///
  /// Temporal section 7.2.2: <https://tc39.es/proposal-temporal/#sec-temporal.duration.from>
  static func durationFrom(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .object(try runtime.makeDuration(try runtime.toTemporalDuration(runtime.argument(call, 0))))
  }

  /// Temporal.Duration.compare ( one, two [ , options ] ), for durations
  /// whose days are 24 hours: a relativeTo option is not supported yet.
  ///
  /// Temporal section 7.2.3: <https://tc39.es/proposal-temporal/#sec-temporal.duration.compare>
  static func durationCompare(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let one = try runtime.toTemporalDuration(runtime.argument(call, 0))
    let two = try runtime.toTemporalDuration(runtime.argument(call, 1))
    let options = try runtime.temporalOptions(runtime.argument(call, 2))
    try runtime.rejectRelativeTo(options)
    if one == two { return .number(0) }
    if one.defaultLargestUnit < .day || two.defaultLargestUnit < .day {
      throw runtime.makeError(
        .rangeError, "Comparing years, months, or weeks needs a relativeTo option")
    }
    let first = one.timeNanoseconds + Int128(one.days) * TemporalUnit.day.nanoseconds
    let second = two.timeNanoseconds + Int128(two.days) * TemporalUnit.day.nanoseconds
    return .number(first < second ? -1 : first > second ? 1 : 0)
  }

  /// GetTemporalRelativeToOption, until the date types exist: nothing when
  /// the option is absent, a TypeError for a property bag without a
  /// year, a month, or a day or for a primitive other than a string, and
  /// an Error saying so for anything else.
  ///
  /// Temporal section 7.5.4: <https://tc39.es/proposal-temporal/#sec-temporal-gettemporalrelativetooption>
  mutating func rejectRelativeTo(_ options: JSObject?) throws(JSThrow) {
    guard let options else { return }
    let value = try get(options, heap.propertyKey("relativeTo"), receiver: .object(options))
    if value.isUndefined { return }
    if let bag = value.object {
      var present: [String: Bool] = [:]
      for name in ["day", "month", "monthCode", "year"] {
        present[name] = !(try get(bag, heap.propertyKey(name), receiver: value)).isUndefined
      }
      if present["day"] != true || present["year"] != true
        || (present["month"] != true && present["monthCode"] != true)
      {
        throw makeError(.typeError, "relativeTo needs a year, a month, and a day")
      }
    } else if value.string == nil {
      throw makeError(.typeError, "relativeTo must be an object or a string")
    }
    throw makeError(.error, "A relativeTo option is not supported yet")
  }

  /// ToTemporalDuration: a duration's fields, an ISO 8601 duration
  /// string's, or a duration-like object's; a RangeError when they are out
  /// of range.
  ///
  /// Temporal section 7.5.13: <https://tc39.es/proposal-temporal/#sec-temporal-totemporalduration>
  mutating func toTemporalDuration(_ item: JSValue) throws(JSThrow) -> DurationRecord {
    if let record = durationRecord(of: item) { return record }
    var record = DurationRecord()
    if item.isObject {
      let partial = try partialDurationRecord(item)
      for (index, value) in partial.enumerated() {
        if let value { record.values[index] = value }
      }
    } else {
      guard let string = item.string else {
        throw makeError(.typeError, "\(display(item)) is not a duration or a duration string")
      }
      let text = heap.repairedSwiftString(of: string)
      guard let parsed = DurationStringParser.parse(text) else {
        throw makeError(.rangeError, "\(text) is not a duration string")
      }
      record = parsed
    }
    guard record.isValid else { throw makeError(.rangeError, "The duration is out of range") }
    return record
  }
}
