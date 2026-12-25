import Intl
import JSHeap

/// ECMA-402's option readers and SupportedLocales, which every Intl
/// constructor shares.
extension JSRuntime {
  /// GetOption ( options, "localeMatcher", string, « "lookup", "best fit" »,
  /// "best fit" ). Both matchers are LookupMatcher.
  mutating func localeMatcherOption(_ options: JSObject) throws(JSThrow) -> String {
    try stringOption(options, "localeMatcher", allowed: ["lookup", "best fit"]) ?? "best fit"
  }

  /// GetNumberOption ( options, property, minimum, maximum, fallback ).
  ///
  /// ECMA-402 section 9.2.15: <https://tc39.es/ecma402/#sec-getnumberoption>
  mutating func numberOption(
    _ options: JSObject, _ name: String, minimum: Int, maximum: Int, fallback: Int
  ) throws(JSThrow) -> Int {
    let value = try get(options, heap.propertyKey(name), receiver: .object(options))
    return try defaultNumberOption(value, name, minimum: minimum, maximum: maximum) ?? fallback
  }

  /// DefaultNumberOption ( value, minimum, maximum, fallback ), with nil
  /// for undefined: the value's integer part, after a RangeError for NaN or
  /// a value out of range.
  ///
  /// ECMA-402 section 9.2.14: <https://tc39.es/ecma402/#sec-defaultnumberoption>
  mutating func defaultNumberOption(_ value: JSValue, _ name: String, minimum: Int, maximum: Int)
    throws(JSThrow) -> Int?
  {
    if value.isUndefined { return nil }
    let number = try toNumber(value)
    guard !number.isNaN, number >= Double(minimum), number <= Double(maximum) else {
      throw makeError(.rangeError, "\(name) must be from \(minimum) to \(maximum)")
    }
    return Int(number.rounded(.down))
  }

  /// SupportedLocales ( availableLocales, requestedLocales, options ), as
  /// each constructor's `supportedLocalesOf` calls it.
  ///
  /// ECMA-402 section 9.2.10: <https://tc39.es/ecma402/#sec-supportedlocales>
  mutating func supportedLocales(_ available: AvailableLocales, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let requested = try canonicalizeLocaleList(argument(call, 0))
    let options = try coerceOptionsToObject(argument(call, 1))
    _ = heap.root(.object(options))
    _ = try localeMatcherOption(options)
    let supported = available.lookupSupportedLocales(requested)
    let elements = supported.map { JSValue.string(heap.makeString($0)) }
    return .object(try makeArray(elements, prototype: currentRealm.arrayPrototype))
  }
}
