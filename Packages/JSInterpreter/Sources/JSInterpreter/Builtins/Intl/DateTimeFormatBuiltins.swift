import Intl
import JSHeap

/// Intl.DateTimeFormat (ECMA-402 section 11), over the Intl package's
/// DateTimeFormat.
extension JSRuntime {
  mutating func installDateTimeFormatBuiltins(_ context: inout RealmContext, on intl: JSObject) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.intlDateTimeFormatPrototype] = prototype
    let constructor = defineConstructor(
      "DateTimeFormat", 0, prototype: prototype, context, on: intl,
      Self.dateTimeFormatConstructor)
    defineMethod(constructor, "supportedLocalesOf", 1, context) { runtime, call throws(JSThrow) in
      try runtime.supportedLocales(DateTimeFormat.availableLocales, call)
    }
    defineGetter(
      prototype, key: heap.propertyKey("format"), name: "format", context,
      Self.dateTimeFormatFormatGetter)
    defineMethod(prototype, "formatRange", 2, context, Self.dateTimeFormatFormatRange)
    defineMethod(
      prototype, "formatRangeToParts", 2, context, Self.dateTimeFormatFormatRangeToParts)
    defineMethod(prototype, "formatToParts", 1, context, Self.dateTimeFormatFormatToParts)
    defineMethod(prototype, "resolvedOptions", 0, context, Self.dateTimeFormatResolvedOptions)
    defineToStringTag(prototype, "Intl.DateTimeFormat")
  }

  /// Intl.DateTimeFormat ( [ locales [ , options ] ] ), called as a
  /// function too, as a new object; the optional legacy constructor mode
  /// is not supported.
  ///
  /// ECMA-402 section 11.1.1: <https://tc39.es/ecma402/#sec-intl.datetimeformat>
  static func dateTimeFormatConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let newTarget = call.newTarget.isUndefined ? call.callee : call.newTarget
    let prototype = try runtime.prototype(from: newTarget) { $0[.intlDateTimeFormatPrototype] }
    let dateTimeFormat = runtime.makeObject(prototype: prototype, slots: .intlDateTimeFormat)
    _ = runtime.heap.root(.object(dateTimeFormat))
    let record = try runtime.createDateTimeFormat(
      locales: runtime.argument(call, 0), options: runtime.argument(call, 1), required: .any,
      defaults: .date)
    runtime.setDateTimeFormatRecord(record, of: dateTimeFormat)
    return .object(dateTimeFormat)
  }

  /// CreateDateTimeFormat's steps from CanonicalizeLocaleList on, reading
  /// the options in the specification's order.
  ///
  /// ECMA-402 section 11.1.2: <https://tc39.es/ecma402/#sec-createdatetimeformat>
  mutating func createDateTimeFormat(
    locales: JSValue, options value: JSValue, required: DateTimeFormatNeed,
    defaults: DateTimeFormatNeed, toLocaleStringTimeZone: String? = nil
  ) throws(JSThrow) -> DateTimeFormatRecord {
    let requested = try canonicalizeLocaleList(locales)
    let options = try coerceOptionsToObject(value)
    _ = heap.root(.object(options))
    _ = try localeMatcherOption(options)
    var requestedValues: [String: String?] = [:]
    if let calendar = try typeOption(options, "calendar", key: "ca") {
      requestedValues["ca"] = calendar.value.joined(separator: "-")
    }
    if let numberingSystem = try typeOption(options, "numberingSystem", key: "nu") {
      requestedValues["nu"] = numberingSystem.value.joined(separator: "-")
    }
    let hour12 = try booleanOption(options, "hour12")
    let hourCycles = ["h11", "h12", "h23", "h24"]
    let hourCycle = try stringOption(options, "hourCycle", allowed: hourCycles)
    // hour12 makes [[hc]] null, which drops a -u-hc- keyword.
    if hour12 != nil {
      requestedValues.updateValue(nil, forKey: "hc")
    } else if let hourCycle {
      requestedValues["hc"] = hourCycle
    }
    let resolved = DateTimeFormat.availableLocales.resolveLocale(
      requested, options: requestedValues, relevantExtensionKeys: ["ca", "hc", "nu"],
      localeData: Self.dateTimeFormatLocaleData)
    let hourCycleResolved = Self.resolvedHourCycle(
      hour12: hour12, requested: resolved.values["hc"], dataLocale: resolved.dataLocale)
    let timeZone = try dateTimeFormatTimeZone(options, toLocaleStringTimeZone)
    let (components, explicit) = try dateTimeComponentOptions(options)
    _ = try stringOption(options, "formatMatcher", allowed: ["basic", "best fit"])
    let styles = DateTimeStyle.allCases.map(\.rawValue)
    let dateStyle = try stringOption(options, "dateStyle", allowed: styles)
    let timeStyle = try stringOption(options, "timeStyle", allowed: styles)
    let hasStyle = dateStyle != nil || timeStyle != nil
    if hasStyle {
      try checkDateTimeStyles(
        explicit: explicit, required: required, dateStyle: dateStyle, timeStyle: timeStyle)
    }
    let formatOptions = DateTimeFormatOptions(
      locale: resolved.dataLocale, calendar: resolved.values["ca"] ?? "gregory",
      numberingSystem: resolved.values["nu"] ?? "latn", timeZone: timeZone,
      hourCycle: hourCycleResolved,
      components: hasStyle
        ? DateTimeComponents()
        : Self.withDefaults(components, required: required, defaults: defaults),
      dateStyle: dateStyle.flatMap(DateTimeStyle.init(rawValue:)),
      timeStyle: timeStyle.flatMap(DateTimeStyle.init(rawValue:)))
    return DateTimeFormatRecord(
      locale: resolved.locale, options: formatOptions, requested: components)
  }

  /// [[LocaleData]] for `ca`, `hc`, and `nu`: the Intl package's calendars
  /// and hour cycles, and Intl.NumberFormat's numbering systems.
  static func dateTimeFormatLocaleData(locale: String, key: String) -> [String?] {
    if key == "nu" { return numberingSystemsOfLocale(locale) }
    return DateTimeFormat.localeData(locale: locale, key: key)
  }

  /// The `timeZone` option: the system's time zone when it is undefined,
  /// else an offset or an available named time zone, as Temporal reads one.
  /// A ZonedDateTime's `toLocaleString` gives its own time zone, and the
  /// option must then be undefined.
  ///
  /// ECMA-402 section 11.1.2 steps 27 to 32: <https://tc39.es/ecma402/#sec-createdatetimeformat>
  mutating func dateTimeFormatTimeZone(_ options: JSObject, _ toLocaleStringTimeZone: String?)
    throws(JSThrow) -> String
  {
    let value = try get(options, heap.propertyKey("timeZone"), receiver: .object(options))
    if let toLocaleStringTimeZone {
      guard value.isUndefined else {
        throw makeError(.typeError, "A ZonedDateTime is formatted in its own time zone")
      }
      return toLocaleStringTimeZone
    }
    if value.isUndefined { return systemTimeZone.identifier }
    let name = heap.repairedSwiftString(of: try toString(value))
    guard let timeZone = TemporalTimeZone(identifier: name) else {
      throw makeError(.rangeError, "\(name) is not a valid time zone")
    }
    return timeZone.identifier
  }

  /// The TypeErrors of styles given with components, or a style the caller
  /// does not take.
  mutating func checkDateTimeStyles(
    explicit: Bool, required: DateTimeFormatNeed, dateStyle: String?, timeStyle: String?
  ) throws(JSThrow) {
    if explicit {
      throw makeError(.typeError, "dateStyle and timeStyle cannot be used with other options")
    }
    if required == .date, timeStyle != nil {
      throw makeError(.typeError, "timeStyle cannot be used to format a date only")
    }
    if required == .time, dateStyle != nil {
      throw makeError(.typeError, "dateStyle cannot be used to format a time only")
    }
  }

  /// RequireInternalSlot(dateTimeFormat, [[InitializedDateTimeFormat]]).
  mutating func thisDateTimeFormat(_ call: HostCall, _ method: String)
    throws(JSThrow) -> (JSObject, DateTimeFormatRecord)
  {
    guard let record = dateTimeFormatRecord(of: call.this), let object = call.this.object else {
      throw makeError(
        .typeError, "Intl.DateTimeFormat.prototype.\(method) called on an incompatible receiver")
    }
    return (object, record)
  }
}
