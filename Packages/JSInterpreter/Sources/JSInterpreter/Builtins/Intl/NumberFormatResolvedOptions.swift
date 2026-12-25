import Intl
import JSHeap

extension JSRuntime {
  /// Intl.NumberFormat.prototype.resolvedOptions ( ).
  ///
  /// ECMA-402 section 16.3.5: <https://tc39.es/ecma402/#sec-intl.numberformat.prototype.resolvedoptions>
  static func numberFormatResolvedOptions(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (_, record) = try runtime.thisNumberFormat(call, "resolvedOptions")
    let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    _ = runtime.heap.root(.object(object))
    for (name, value) in runtime.resolvedNumberFormatOptions(record) {
      try runtime.createDataPropertyOrThrow(object, runtime.heap.propertyKey(name), value)
    }
    return .object(object)
  }

  /// The resolved options in Table 26's order, without the slots a style
  /// or notation does not have.
  mutating func resolvedNumberFormatOptions(_ record: NumberFormatRecord) -> [(String, JSValue)] {
    var strings: [(String, String)] = [
      ("locale", record.locale), ("numberingSystem", record.numberingSystem),
      ("style", record.style),
    ]
    if let currency = record.currency {
      strings += [
        ("currency", currency), ("currencyDisplay", record.currencyDisplay),
        ("currencySign", record.currencySign),
      ]
    }
    if let unit = record.unit {
      strings += [("unit", unit), ("unitDisplay", record.unitDisplay)]
    }
    var options = strings.map { ($0.0, JSValue.string(heap.makeString($0.1))) }
    options += resolvedDigitOptions(record.digitSlots)
    let grouping = record.useGrouping.map { JSValue.string(heap.makeString($0)) } ?? .false
    options.append(("useGrouping", grouping))
    options.append(("notation", .string(heap.makeString(record.notation))))
    if record.notation == "compact" {
      options.append(("compactDisplay", .string(heap.makeString(record.compactDisplay))))
    }
    options.append(("signDisplay", .string(heap.makeString(record.signDisplay))))
    options += resolvedRoundingOptions(record.digitSlots)
    return options
  }
}
