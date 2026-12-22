import JSHeap

/// Temporal.Duration.prototype.with and the partial records it reads.
extension JSRuntime {
  /// Temporal.Duration.prototype.with ( temporalDurationLike ).
  ///
  /// Temporal section 7.3.15: <https://tc39.es/proposal-temporal/#sec-temporal.duration.prototype.with>
  static func durationWith(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    var record = try runtime.thisDuration(call, "with")
    let partial = try runtime.partialDurationRecord(runtime.argument(call, 0))
    for (index, value) in partial.enumerated() {
      if let value { record.values[index] = value }
    }
    return .object(try runtime.makeDuration(record))
  }

  /// ToTemporalPartialDurationRecord: the fields an object gives, read in
  /// alphabetical order, each nil when undefined; a TypeError for a
  /// primitive or an object that gives none. In the constructor's order.
  ///
  /// Temporal section 7.5.18: <https://tc39.es/proposal-temporal/#sec-temporal-totemporalpartialdurationrecord>
  mutating func partialDurationRecord(_ value: JSValue) throws(JSThrow) -> [Double?] {
    guard let object = value.object else {
      throw makeError(.typeError, "A duration-like value must be an object")
    }
    var fields = [Double?](repeating: nil, count: DurationRecord.fieldNames.count)
    let names = DurationRecord.fieldNames
    let alphabetical = names.indices.sorted { names[$0] < names[$1] }
    for index in alphabetical {
      let field = try get(object, heap.propertyKey(names[index]), receiver: value)
      if !field.isUndefined { fields[index] = try toIntegerIfIntegral(field) }
    }
    if fields.allSatisfy({ $0 == nil }) {
      throw makeError(.typeError, "A duration-like object must have at least one duration field")
    }
    return fields
  }
}
