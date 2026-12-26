import Intl
import JSHeap

/// Intl.NumberFormat.prototype's `formatRange` and `formatRangeToParts`,
/// over the Intl package's PartitionNumberRangePattern.
extension JSRuntime {
  /// Intl.NumberFormat.prototype.formatRange ( start, end ).
  ///
  /// ECMA-402 section 16.3.5: <https://tc39.es/ecma402/#sec-intl.numberformat.prototype.formatrange>
  static func numberFormatFormatRange(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let parts = try runtime.numberRangeParts(call, "formatRange")
    return .string(runtime.heap.makeString(parts.map(\.value).joined()))
  }

  /// Intl.NumberFormat.prototype.formatRangeToParts ( start, end ).
  ///
  /// ECMA-402 section 16.3.6: <https://tc39.es/ecma402/#sec-intl.numberformat.prototype.formatrangetoparts>
  static func numberFormatFormatRangeToParts(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let parts = try runtime.numberRangeParts(call, "formatRangeToParts")
    let array = try runtime.makeArray([], prototype: runtime.currentRealm.arrayPrototype)
    _ = runtime.heap.root(.object(array))
    for (index, part) in parts.enumerated() {
      let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
      let fields = [
        ("type", part.type.rawValue), ("value", part.value), ("source", part.source.rawValue),
      ]
      for (name, value) in fields {
        try runtime.createDataPropertyOrThrow(
          object, runtime.heap.propertyKey(name), .string(runtime.heap.makeString(value)))
      }
      try runtime.createDataPropertyOrThrow(array, runtime.indexKey(index), .object(object))
    }
    return .object(array)
  }

  /// The steps both methods share: the receiver checked, both ends read
  /// with ToIntlMathematicalValue, and PartitionNumberRangePattern.
  private mutating func numberRangeParts(_ call: HostCall, _ method: String)
    throws(JSThrow) -> [NumberRangePart]
  {
    let (_, record) = try thisNumberFormat(call, method)
    let start = argument(call, 0)
    let end = argument(call, 1)
    if start.isUndefined || end.isUndefined {
      throw makeError(.typeError, "Intl.NumberFormat.prototype.\(method) needs a start and an end")
    }
    let startValue = try toIntlMathematicalValue(start)
    let endValue = try toIntlMathematicalValue(end)
    guard let parts = partitionNumberRangePattern(startValue, endValue, record.formatOptions) else {
      throw makeError(.rangeError, "A range of numbers cannot start or end with NaN")
    }
    return parts
  }
}
