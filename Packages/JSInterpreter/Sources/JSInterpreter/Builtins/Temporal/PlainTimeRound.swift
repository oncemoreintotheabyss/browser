import JSHeap

/// Temporal.PlainTime.prototype.round and with.
extension JSRuntime {
  /// Temporal.PlainTime.prototype.round ( roundTo ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaintime.prototype.round>
  static func plainTimeRound(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let time = try runtime.thisPlainTime(call, "round")
    let options = try runtime.unitOptions(runtime.argument(call, 0), shorthand: "smallestUnit")
    let increment = try runtime.roundingIncrement(options)
    let mode = try runtime.roundingMode(options, fallback: .halfExpand)
    guard let smallest = try runtime.unitOption(options, "smallestUnit")?.unit,
      !smallest.isDateUnit
    else {
      throw runtime.makeError(.rangeError, "round needs a smallestUnit of hours or smaller")
    }
    try runtime.validateIncrement(increment, smallest: smallest, largest: smallest)
    let rounded = mode.round(
      time.nanosecondsSinceMidnight, toIncrement: increment * smallest.nanoseconds)
    return .object(runtime.makePlainTime(TimeRecord(wrapping: rounded)))
  }

  /// Temporal.PlainTime.prototype.with ( temporalTimeLike [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.plaintime.prototype.with>
  static func plainTimeWith(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let time = try runtime.thisPlainTime(call, "with")
    let item = runtime.argument(call, 0)
    guard try runtime.isPartialTemporalObject(item) else {
      throw runtime.makeError(.typeError, "with needs an object of time fields")
    }
    let fields = try runtime.temporalTimeRecord(item, completing: time)
    let isConstrained = try runtime.overflowOption(
      runtime.temporalOptions(runtime.argument(call, 1)))
    return .object(
      runtime.makePlainTime(try runtime.regulatedTime(fields, isConstrained: isConstrained)))
  }

  /// IsPartialTemporalObject: an object that is no Temporal value and has
  /// no `calendar` or `timeZone` property.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-ispartialtemporalobject>
  mutating func isPartialTemporalObject(_ value: JSValue) throws(JSThrow) -> Bool {
    guard let object = value.object else { return false }
    if hasSlots(value, .temporalPlainDate) || hasSlots(value, .temporalPlainTime) { return false }
    let calendar = try get(object, heap.propertyKey("calendar"), receiver: value)
    guard calendar.isUndefined else { return false }
    let timeZone = try get(object, heap.propertyKey("timeZone"), receiver: value)
    return timeZone.isUndefined
  }
}
