import Intl
import JSHeap

/// The Intl Locale Info proposal's methods of Intl.Locale.prototype, over
/// the Intl package's `LocaleInfo`.
///
/// Intl Locale Info: <https://tc39.es/proposal-intl-locale-info/>
extension JSRuntime {
  /// The methods that return a list of strings, by name.
  static let localeListMethods: [(String, @Sendable (LanguageTag) -> [String])] = [
    ("getCalendars", { LocaleInfo.calendars(of: $0) }),
    ("getCollations", { LocaleInfo.collations(of: $0) }),
    ("getHourCycles", { LocaleInfo.hourCycles(of: $0) }),
    ("getNumberingSystems", { LocaleInfo.numberingSystems(of: $0) }),
  ]

  mutating func installLocaleInfoMethods(_ prototype: JSObject, _ context: RealmContext) {
    for (name, list) in Self.localeListMethods {
      defineMethod(prototype, name, 0, context) { runtime, call throws(JSThrow) in
        let tag = try runtime.thisLocale(call, name)
        return .object(try runtime.makeStringArray(list(tag)))
      }
    }
    defineMethod(prototype, "getTextInfo", 0, context, Self.localeGetTextInfo)
    defineMethod(prototype, "getTimeZones", 0, context, Self.localeGetTimeZones)
    defineMethod(prototype, "getWeekInfo", 0, context, Self.localeGetWeekInfo)
  }

  /// Intl.Locale.prototype.getTextInfo ( ): an object with the locale's
  /// `direction`, or with none where it is unknown.
  static func localeGetTextInfo(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let tag = try runtime.thisLocale(call, "getTextInfo")
    let info = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    _ = runtime.heap.root(.object(info))
    if let direction = LocaleInfo.textDirection(of: tag) {
      let value = JSValue.string(runtime.heap.makeString(direction))
      try runtime.createDataPropertyOrThrow(info, runtime.heap.propertyKey("direction"), value)
    }
    return .object(info)
  }

  /// Intl.Locale.prototype.getTimeZones ( ): the time zones of the locale's
  /// region, or undefined without a region subtag.
  static func localeGetTimeZones(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let tag = try runtime.thisLocale(call, "getTimeZones")
    guard let zones = LocaleInfo.timeZones(of: tag) else { return .undefined }
    return .object(try runtime.makeStringArray(zones))
  }

  /// Intl.Locale.prototype.getWeekInfo ( ): an object with the locale's
  /// `firstDay` and `weekend`.
  static func localeGetWeekInfo(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let tag = try runtime.thisLocale(call, "getWeekInfo")
    let week = LocaleInfo.weekInfo(of: tag)
    let info = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    _ = runtime.heap.root(.object(info))
    let weekend = try runtime.makeArray(
      week.weekend.map { JSValue.number(Double($0)) },
      prototype: runtime.currentRealm.arrayPrototype)
    _ = runtime.heap.root(.object(weekend))
    try runtime.createDataPropertyOrThrow(
      info, runtime.heap.propertyKey("firstDay"), .number(Double(week.firstDay)))
    try runtime.createDataPropertyOrThrow(
      info, runtime.heap.propertyKey("weekend"), .object(weekend))
    return .object(info)
  }

  /// CreateArrayFromList of strings, in the running realm.
  mutating func makeStringArray(_ strings: [String]) throws(JSThrow) -> JSObject {
    let elements = strings.map { JSValue.string(heap.makeString($0)) }
    return try makeArray(elements, prototype: currentRealm.arrayPrototype)
  }
}
