import Intl
import JSHeap

/// Intl.DurationFormat (ECMA-402 section 13), over the Intl package's
/// DurationFormat.
extension JSRuntime {
  /// [[AvailableLocales]]: the host's locales, since every locale has unit
  /// and list patterns by falling back to CLDR's root.
  static var durationFormatLocales: AvailableLocales { .system }

  mutating func installDurationFormatBuiltins(_ context: inout RealmContext, on intl: JSObject) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.intlDurationFormatPrototype] = prototype
    let constructor = defineConstructor(
      "DurationFormat", 0, prototype: prototype, context, on: intl,
      Self.durationFormatConstructor)
    defineMethod(constructor, "supportedLocalesOf", 1, context) { runtime, call throws(JSThrow) in
      try runtime.supportedLocales(Self.durationFormatLocales, call)
    }
    defineMethod(prototype, "format", 1, context, Self.durationFormatFormat)
    defineMethod(prototype, "formatToParts", 1, context, Self.durationFormatFormatToParts)
    defineMethod(prototype, "resolvedOptions", 0, context, Self.durationFormatResolvedOptions)
    defineToStringTag(prototype, "Intl.DurationFormat")
  }

  /// Intl.DurationFormat ( [ locales [ , options ] ] ).
  ///
  /// ECMA-402 section 13.1.1: <https://tc39.es/ecma402/#sec-Intl.DurationFormat>
  static func durationFormatConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Intl.DurationFormat requires 'new'")
    }
    let prototype = try runtime.prototype(from: call.newTarget) {
      $0[.intlDurationFormatPrototype]
    }
    let durationFormat = runtime.makeObject(prototype: prototype, slots: .intlDurationFormat)
    _ = runtime.heap.root(.object(durationFormat))
    let record = try runtime.durationFormatRecord(
      runtime.argument(call, 0), runtime.argument(call, 1))
    runtime.setDurationFormatRecord(record, of: durationFormat)
    return .object(durationFormat)
  }

  /// The constructor's steps after it makes the object: the locale and
  /// options read and resolved into the format's record.
  mutating func durationFormatRecord(_ locales: JSValue, _ optionsValue: JSValue)
    throws(JSThrow) -> DurationFormatRecord
  {
    let requested = try canonicalizeLocaleList(locales)
    let options = try temporalOptions(optionsValue)
    if let options { _ = heap.root(.object(options)) }
    _ = try stringOption(options, "localeMatcher", allowed: ["lookup", "best fit"])
    var numberingSystem: UnicodeKeyword?
    if let options {
      numberingSystem = try typeOption(options, "numberingSystem", key: "nu")
    }
    let requestedSystem = numberingSystem.map { ["nu": $0.value.joined(separator: "-")] } ?? [:]
    let resolved = Self.durationFormatLocales.resolveLocale(
      requested, options: requestedSystem, relevantExtensionKeys: ["nu"]
    ) { locale, _ in Self.numberingSystemsOfLocale(locale) }
    let styles = DurationFormatStyle.allCases.map(\.rawValue)
    let styleName = try stringOption(options, "style", allowed: styles) ?? "short"
    let style = DurationFormatStyle(rawValue: styleName) ?? .short
    let units = try durationUnitOptions(options, style: style, locale: resolved.dataLocale)
    let fractionalDigits = try fractionalDigitsOption(options)
    let formatOptions = DurationFormatOptions(
      locale: resolved.dataLocale, numberingSystem: resolved.values["nu"] ?? "latn",
      style: style, units: units, fractionalDigits: fractionalDigits)
    return DurationFormatRecord(locale: resolved.locale, options: formatOptions)
  }

  /// GetDurationUnitOptions for each unit in turn, each unit's style
  /// deciding the next one's.
  ///
  /// ECMA-402: <https://tc39.es/ecma402/#sec-getdurationunitoptions>
  private mutating func durationUnitOptions(
    _ options: JSObject?, style: DurationFormatStyle, locale: String
  ) throws(JSThrow) -> [DurationUnit: DurationUnitOptions] {
    let twoDigitHours = ClockPattern.of(locale: locale).twoDigitHours
    let displays = DurationUnitDisplay.allCases.map(\.rawValue)
    var units: [DurationUnit: DurationUnitOptions] = [:]
    var previous: DurationUnitStyle?
    for unit in DurationUnit.allCases {
      let allowed = unit.styles.map(\.rawValue)
      let given = try stringOption(options, unit.rawValue, allowed: allowed)
      let (unitStyle, displayDefault) = unit.style(
        given: given.flatMap(DurationUnitStyle.init(rawValue:)), baseStyle: style,
        previous: previous)
      let displayName = try stringOption(options, unit.displayOption, allowed: displays)
      let display = displayName.flatMap(DurationUnitDisplay.init(rawValue:)) ?? displayDefault
      guard
        let resolved = unit.options(
          style: unitStyle, display: display, previous: previous, twoDigitHours: twoDigitHours)
      else {
        throw makeError(
          .rangeError, "\(unit.rawValue) cannot be \(unitStyle.rawValue) with \(display.rawValue)")
      }
      units[unit] = resolved
      if unit.setsNextStyle { previous = resolved.style }
    }
    return units
  }

  /// GetNumberOption ( options, "fractionalDigits", 0, 9, undefined ).
  private mutating func fractionalDigitsOption(_ options: JSObject?) throws(JSThrow) -> Int? {
    guard let options else { return nil }
    let value = try get(
      options, heap.propertyKey("fractionalDigits"), receiver: .object(options))
    return try defaultNumberOption(value, "fractionalDigits", minimum: 0, maximum: 9)
  }
}

extension DurationUnit {
  /// Whether the unit's style is the previous style for the unit after it:
  /// hours through microseconds.
  fileprivate var setsNextStyle: Bool {
    switch self {
    case .years, .months, .weeks, .days, .nanoseconds: false
    case .hours, .minutes, .seconds, .milliseconds, .microseconds: true
    }
  }
}
