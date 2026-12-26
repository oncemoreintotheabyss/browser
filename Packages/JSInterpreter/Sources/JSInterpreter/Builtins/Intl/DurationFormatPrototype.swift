import Intl
import JSHeap

/// Intl.DurationFormat.prototype's `format`, `formatToParts`, and
/// `resolvedOptions`.
extension JSRuntime {
  /// Intl.DurationFormat.prototype.format ( duration ).
  ///
  /// ECMA-402 section 13.3.3: <https://tc39.es/ecma402/#sec-Intl.DurationFormat.prototype.format>
  static func durationFormatFormat(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let parts = try runtime.durationParts(call, "format")
    return .string(runtime.heap.makeString(parts.map(\.value).joined()))
  }

  /// Intl.DurationFormat.prototype.formatToParts ( duration ).
  ///
  /// ECMA-402 section 13.3.4: <https://tc39.es/ecma402/#sec-Intl.DurationFormat.prototype.formatToParts>
  static func durationFormatFormatToParts(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let parts = try runtime.durationParts(call, "formatToParts")
    let array = try runtime.makeArray([], prototype: runtime.currentRealm.arrayPrototype)
    _ = runtime.heap.root(.object(array))
    for (index, part) in parts.enumerated() {
      let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
      var fields = [("type", part.type.rawValue), ("value", part.value)]
      if let unit = part.unit { fields.append(("unit", unit)) }
      for (name, value) in fields {
        try runtime.createDataPropertyOrThrow(
          object, runtime.heap.propertyKey(name), .string(runtime.heap.makeString(value)))
      }
      try runtime.createDataPropertyOrThrow(array, runtime.indexKey(index), .object(object))
    }
    return .object(array)
  }

  /// The steps both methods share: the receiver checked, the duration read
  /// as Temporal's ToTemporalDuration reads it, and
  /// PartitionDurationFormatPattern.
  private mutating func durationParts(_ call: HostCall, _ method: String)
    throws(JSThrow) -> [DurationFormatPart]
  {
    let record = try thisDurationFormat(call, method)
    let duration = try toTemporalDuration(argument(call, 0))
    return durationFormatParts(record, duration)
  }

  /// PartitionDurationFormatPattern of a duration under a format's record.
  func durationFormatParts(_ record: DurationFormatRecord, _ duration: DurationRecord)
    -> [DurationFormatPart]
  {
    var fields: [DurationUnit: DecimalValue] = [:]
    for (unit, value) in zip(DurationUnit.allCases, duration.values) {
      fields[unit] = DecimalValue(exactly: value)
    }
    return DurationFormat(record.options).parts(of: DurationFields(fields))
  }

  /// Intl.DurationFormat.prototype.resolvedOptions ( ), in Table 23's
  /// order, a fractional unit's style shown as `numeric`.
  ///
  /// ECMA-402 section 13.3.5: <https://tc39.es/ecma402/#sec-Intl.DurationFormat.prototype.resolvedOptions>
  static func durationFormatResolvedOptions(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let record = try runtime.thisDurationFormat(call, "resolvedOptions")
    let options = record.options
    let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    _ = runtime.heap.root(.object(object))
    var strings = [
      ("locale", record.locale), ("numberingSystem", options.numberingSystem),
      ("style", options.style.rawValue),
    ]
    for unit in DurationUnit.allCases {
      guard let unitOptions = options.units[unit] else { continue }
      let style = unitOptions.style == .fractional ? "numeric" : unitOptions.style.rawValue
      strings += [(unit.rawValue, style), (unit.displayOption, unitOptions.display.rawValue)]
    }
    for (name, value) in strings {
      try runtime.createDataPropertyOrThrow(
        object, runtime.heap.propertyKey(name), .string(runtime.heap.makeString(value)))
    }
    if let digits = options.fractionalDigits {
      try runtime.createDataPropertyOrThrow(
        object, runtime.heap.propertyKey("fractionalDigits"), .number(Double(digits)))
    }
    return .object(object)
  }
}
