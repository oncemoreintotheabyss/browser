import Foundation
import Intl
import JSHeap

/// Intl.supportedValuesOf, over the Intl package's lists and the time zones
/// Temporal knows.
extension JSRuntime {
  /// AvailableCanonicalTimeZones: Foundation's named time zones but `GMT`,
  /// which is UTC, with `UTC` and the `Etc/GMT` offsets, in code unit
  /// order.
  ///
  /// ECMA-402 section 6.5.3: <https://tc39.es/ecma402/#sec-availablecanonicaltimezones>
  static let availableCanonicalTimeZones: [String] = {
    var names = Set(TimeZone.knownTimeZoneIdentifiers.filter { $0 != "GMT" })
    names.insert("UTC")
    for hours in 1...14 { names.insert("Etc/GMT-\(hours)") }
    for hours in 1...12 { names.insert("Etc/GMT+\(hours)") }
    return names.sorted { $0.utf16.lexicographicallyPrecedes($1.utf16) }
  }()

  /// Intl.supportedValuesOf ( key ).
  ///
  /// ECMA-402 section 8.3.2: <https://tc39.es/ecma402/#sec-intl.supportedvaluesof>
  static func intlSupportedValuesOf(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let key = runtime.heap.repairedSwiftString(of: try runtime.toString(runtime.argument(call, 0)))
    let values: [String]
    switch key {
    case "calendar": values = SupportedValues.calendars
    case "collation": values = SupportedValues.collations
    case "currency": values = SupportedValues.currencies
    case "numberingSystem": values = SupportedValues.numberingSystems
    case "timeZone": values = availableCanonicalTimeZones
    case "unit": values = SupportedValues.units
    default: throw runtime.makeError(.rangeError, "\(key) is not a key of Intl.supportedValuesOf")
    }
    let elements = values.map { JSValue.string(runtime.heap.makeString($0)) }
    return .object(try runtime.makeArray(elements, prototype: runtime.currentRealm.arrayPrototype))
  }
}
