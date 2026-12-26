import Intl
import JSHeap

/// Intl.NumberFormat (ECMA-402 section 16), over the Intl package's
/// PartitionNumberPattern.
extension JSRuntime {
  /// [[AvailableLocales]]: the host's locales, regions included (`en-IN`
  /// groups digits its own way), since every locale has number formats by
  /// falling back to CLDR's root.
  static var numberFormatLocales: AvailableLocales { .system }

  mutating func installNumberFormatBuiltins(_ context: inout RealmContext, on intl: JSObject) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.intlNumberFormatPrototype] = prototype
    let constructor = defineConstructor(
      "NumberFormat", 0, prototype: prototype, context, on: intl, Self.numberFormatConstructor)
    defineMethod(constructor, "supportedLocalesOf", 1, context) { runtime, call throws(JSThrow) in
      try runtime.supportedLocales(Self.numberFormatLocales, call)
    }
    defineGetter(
      prototype, key: heap.propertyKey("format"), name: "format", context,
      Self.numberFormatFormatGetter)
    defineMethod(prototype, "formatRange", 2, context, Self.numberFormatFormatRange)
    defineMethod(prototype, "formatRangeToParts", 2, context, Self.numberFormatFormatRangeToParts)
    defineMethod(prototype, "formatToParts", 1, context, Self.numberFormatFormatToParts)
    defineMethod(prototype, "resolvedOptions", 0, context, Self.numberFormatResolvedOptions)
    defineToStringTag(prototype, "Intl.NumberFormat")
  }

  /// Intl.NumberFormat ( [ locales [ , options ] ] ), called as a function
  /// too, as a new object; the optional legacy constructor mode is not
  /// supported.
  ///
  /// ECMA-402 section 16.1.1: <https://tc39.es/ecma402/#sec-intl.numberformat>
  static func numberFormatConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let newTarget = call.newTarget.isUndefined ? call.callee : call.newTarget
    let prototype = try runtime.prototype(from: newTarget) { $0[.intlNumberFormatPrototype] }
    let numberFormat = runtime.makeObject(prototype: prototype, slots: .intlNumberFormat)
    _ = runtime.heap.root(.object(numberFormat))
    let record = try runtime.initializeNumberFormat(
      locales: runtime.argument(call, 0), options: runtime.argument(call, 1))
    runtime.setNumberFormatRecord(record, of: numberFormat)
    return .object(numberFormat)
  }

  /// The constructor's steps from CanonicalizeLocaleList on, reading the
  /// options in the specification's order.
  mutating func initializeNumberFormat(locales: JSValue, options value: JSValue)
    throws(JSThrow) -> NumberFormatRecord
  {
    let requested = try canonicalizeLocaleList(locales)
    let options = try coerceOptionsToObject(value)
    _ = heap.root(.object(options))
    _ = try localeMatcherOption(options)
    let numberingSystem = try typeOption(options, "numberingSystem", key: "nu")
    let requestedSystem = numberingSystem.map { ["nu": $0.value.joined(separator: "-")] } ?? [:]
    let resolved = Self.numberFormatLocales.resolveLocale(
      requested, options: requestedSystem, relevantExtensionKeys: ["nu"]
    ) { locale, _ in Self.numberingSystemsOfLocale(locale) }
    let units = try numberFormatUnitOptions(options)
    let notations = ["standard", "scientific", "engineering", "compact"]
    let notation = try stringOption(options, "notation", allowed: notations) ?? "standard"
    let maximumFractionDefault = units.style == "percent" ? 0 : 3
    let currencyFractionDigits = units.currency.map { currencyDigits($0) } ?? 2
    let fractionDefaults =
      units.style == "currency" && notation == "standard"
      ? (currencyFractionDigits, currencyFractionDigits) : (0, maximumFractionDefault)
    let digitSlots = try setNumberFormatDigitOptions(
      options, minimumFractionDefault: fractionDefaults.0,
      maximumFractionDefault: fractionDefaults.1, notation: notation)
    let compactDisplay =
      try stringOption(options, "compactDisplay", allowed: ["short", "long"]) ?? "short"
    let useGrouping = try useGroupingOption(
      options, fallback: notation == "compact" ? "min2" : "auto")
    let signDisplays = NumberSignDisplay.allCases.map(\.rawValue)
    let signDisplay = try stringOption(options, "signDisplay", allowed: signDisplays) ?? "auto"
    return NumberFormatRecord(
      locale: resolved.locale, dataLocale: resolved.dataLocale,
      numberingSystem: resolved.values["nu"] ?? "latn", style: units.style,
      currency: units.currency, currencyDisplay: units.currencyDisplay,
      currencySign: units.currencySign, unit: units.unit, unitDisplay: units.unitDisplay,
      notation: notation, compactDisplay: compactDisplay, useGrouping: useGrouping,
      signDisplay: signDisplay, digitSlots: digitSlots)
  }

  /// The numbering systems NumberFormat supports in a locale, its default
  /// first: the locale's own (`latn` when it has none with digits), then
  /// every other with a digit for each of 0 to 9.
  static func numberingSystemsOfLocale(_ locale: String) -> [String] {
    let own = LanguageTag(parsing: locale).map { LocaleInfo.numberingSystems(of: $0) } ?? []
    var systems = own.filter { NumberingSystems.digits(of: $0) != nil }
    if systems.isEmpty { systems = ["latn"] }
    return systems + SupportedValues.numberingSystems.filter { !systems.contains($0) }
  }

  /// RequireInternalSlot(numberFormat, [[InitializedNumberFormat]]).
  mutating func thisNumberFormat(_ call: HostCall, _ method: String)
    throws(JSThrow) -> (JSObject, NumberFormatRecord)
  {
    guard let object = call.this.object, let record = numberFormatRecord(of: call.this) else {
      throw makeError(
        .typeError, "Intl.NumberFormat.prototype.\(method) called on an incompatible receiver")
    }
    return (object, record)
  }
}
