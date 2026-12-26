import Intl
import JSHeap

/// The internal slots of an Intl.DurationFormat: [[Locale]] and what
/// PartitionDurationFormatPattern writes by.
struct DurationFormatRecord {
  var locale: String
  var options: DurationFormatOptions
}

extension JSRuntime {
  /// Stores a record in an object's slots: the locale, the data locale,
  /// the numbering system, and the style; each unit's style and display;
  /// and [[FractionalDigits]], a Number or undefined.
  mutating func setDurationFormatRecord(_ record: DurationFormatRecord, of object: JSObject) {
    let options = record.options
    var strings = [record.locale, options.locale, options.numberingSystem, options.style.rawValue]
    for unit in DurationUnit.allCases {
      let unitOptions = options.units[unit]
      strings += [unitOptions?.style.rawValue ?? "", unitOptions?.display.rawValue ?? ""]
    }
    var values = strings.map { JSValue.string(heap.makeString($0)) }
    values.append(options.fractionalDigits.map { .number(Double($0)) } ?? .undefined)
    heap.withInternalSlots(of: object) { $0.values = values }
  }

  /// RequireInternalSlot(durationFormat, [[InitializedDurationFormat]]).
  mutating func thisDurationFormat(_ call: HostCall, _ method: String)
    throws(JSThrow) -> DurationFormatRecord
  {
    let stringCount = 4 + 2 * DurationUnit.allCases.count
    guard hasSlots(call.this, .intlDurationFormat), let object = call.this.object,
      let values = heap.internalSlots(of: object)?.values, values.count == stringCount + 1
    else {
      throw makeError(
        .typeError, "Intl.DurationFormat.prototype.\(method) called on an incompatible receiver")
    }
    let strings = values.prefix(stringCount).map {
      $0.string.map { heap.repairedSwiftString(of: $0) } ?? ""
    }
    var units: [DurationUnit: DurationUnitOptions] = [:]
    for (index, unit) in DurationUnit.allCases.enumerated() {
      let style = DurationUnitStyle(rawValue: strings[4 + 2 * index]) ?? .short
      let display = DurationUnitDisplay(rawValue: strings[5 + 2 * index]) ?? .auto
      units[unit] = DurationUnitOptions(style: style, display: display)
    }
    let options = DurationFormatOptions(
      locale: strings[1], numberingSystem: strings[2],
      style: DurationFormatStyle(rawValue: strings[3]) ?? .short, units: units,
      fractionalDigits: values[stringCount].number.map { Int($0) })
    return DurationFormatRecord(locale: strings[0], options: options)
  }
}
