import Intl
import JSHeap
import JSNumerics

/// Intl.RelativeTimeFormat (ECMA-402 section 18), over the Intl package's
/// RelativeTimeFormat.
extension JSRuntime {
  mutating func installRelativeTimeFormatBuiltins(
    _ context: inout RealmContext, on intl: JSObject
  ) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.intlRelativeTimeFormatPrototype] = prototype
    let constructor = defineConstructor(
      "RelativeTimeFormat", 0, prototype: prototype, context, on: intl,
      Self.relativeTimeFormatConstructor)
    defineMethod(constructor, "supportedLocalesOf", 1, context) { runtime, call throws(JSThrow) in
      try runtime.supportedLocales(Self.numberFormatLocales, call)
    }
    defineMethod(prototype, "format", 2, context, Self.relativeTimeFormatFormat)
    defineMethod(prototype, "formatToParts", 2, context, Self.relativeTimeFormatFormatToParts)
    defineMethod(prototype, "resolvedOptions", 0, context, Self.relativeTimeFormatResolvedOptions)
    defineToStringTag(prototype, "Intl.RelativeTimeFormat")
  }

  /// Intl.RelativeTimeFormat ( [ locales [ , options ] ] ), whose
  /// [[AvailableLocales]] are Intl.NumberFormat's.
  ///
  /// ECMA-402 section 18.1.1: <https://tc39.es/ecma402/#sec-Intl.RelativeTimeFormat>
  static func relativeTimeFormatConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Intl.RelativeTimeFormat requires 'new'")
    }
    let prototype = try runtime.prototype(from: call.newTarget) {
      $0[.intlRelativeTimeFormatPrototype]
    }
    let relativeTimeFormat = runtime.makeObject(
      prototype: prototype, slots: .intlRelativeTimeFormat)
    _ = runtime.heap.root(.object(relativeTimeFormat))
    let requested = try runtime.canonicalizeLocaleList(runtime.argument(call, 0))
    let options = try runtime.coerceOptionsToObject(runtime.argument(call, 1))
    _ = runtime.heap.root(.object(options))
    _ = try runtime.localeMatcherOption(options)
    let numberingSystem = try runtime.typeOption(options, "numberingSystem", key: "nu")
    let requestedSystem = numberingSystem.map { ["nu": $0.value.joined(separator: "-")] } ?? [:]
    let resolved = numberFormatLocales.resolveLocale(
      requested, options: requestedSystem, relevantExtensionKeys: ["nu"]
    ) { locale, _ in Self.numberingSystemsOfLocale(locale) }
    let styles = RelativeTimeFormatStyle.allCases.map(\.rawValue)
    let style = try runtime.stringOption(options, "style", allowed: styles) ?? "long"
    let numerics = RelativeTimeFormatNumeric.allCases.map(\.rawValue)
    let numeric = try runtime.stringOption(options, "numeric", allowed: numerics) ?? "always"
    let strings = [
      resolved.locale, resolved.dataLocale, resolved.values["nu"] ?? "latn", style, numeric,
    ]
    let values = strings.map { JSValue.string(runtime.heap.makeString($0)) }
    runtime.heap.withInternalSlots(of: relativeTimeFormat) { $0.values = values }
    return .object(relativeTimeFormat)
  }

  /// RequireInternalSlot(relativeTimeFormat, [[InitializedRelativeTimeFormat]]):
  /// the locale and the Intl package's RelativeTimeFormat.
  mutating func thisRelativeTimeFormat(_ call: HostCall, _ method: String)
    throws(JSThrow) -> (locale: String, format: RelativeTimeFormat)
  {
    guard hasSlots(call.this, .intlRelativeTimeFormat), let object = call.this.object,
      let values = heap.internalSlots(of: object)?.values, values.count == 5
    else {
      throw makeError(
        .typeError,
        "Intl.RelativeTimeFormat.prototype.\(method) called on an incompatible receiver")
    }
    let strings = values.map { $0.string.map { heap.repairedSwiftString(of: $0) } ?? "" }
    let format = RelativeTimeFormat(
      locale: strings[1], numberingSystem: strings[2],
      style: RelativeTimeFormatStyle(rawValue: strings[3]) ?? .long,
      numeric: RelativeTimeFormatNumeric(rawValue: strings[4]) ?? .always)
    return (strings[0], format)
  }

  /// The arguments of `format` and `formatToParts` read and checked as
  /// PartitionRelativeTimePattern does, then its parts.
  ///
  /// ECMA-402 section 18.5.2: <https://tc39.es/ecma402/#sec-PartitionRelativeTimePattern>
  mutating func relativeTimeParts(_ call: HostCall, _ method: String)
    throws(JSThrow) -> [RelativeTimeFormatPart]
  {
    let (_, format) = try thisRelativeTimeFormat(call, method)
    let number = try toNumber(argument(call, 0))
    let unitName = heap.repairedSwiftString(of: try toString(argument(call, 1)))
    guard number.isFinite else {
      throw makeError(.rangeError, "A relative time must be a finite number")
    }
    guard let unit = RelativeTimeUnit(singularOrPlural: unitName) else {
      throw makeError(.rangeError, "\(unitName) is not a unit of relative time")
    }
    let written = JSNumerics.numberToString(number)
    let decimalText = number == 0 && number.sign == .minus ? "-0" : written
    guard let value = DecimalValue(parsing: decimalText) else { return [] }
    return format.parts(of: value, written: written, unit: unit)
  }

  /// Intl.RelativeTimeFormat.prototype.format ( value, unit ).
  ///
  /// ECMA-402 section 18.3.3: <https://tc39.es/ecma402/#sec-Intl.RelativeTimeFormat.prototype.format>
  static func relativeTimeFormatFormat(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let parts = try runtime.relativeTimeParts(call, "format")
    return .string(runtime.heap.makeString(parts.map(\.value).joined()))
  }

  /// Intl.RelativeTimeFormat.prototype.formatToParts ( value, unit ): each
  /// part's type and value, and the unit of a piece of the number.
  ///
  /// ECMA-402 section 18.3.4: <https://tc39.es/ecma402/#sec-Intl.RelativeTimeFormat.prototype.formatToParts>
  static func relativeTimeFormatFormatToParts(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let parts = try runtime.relativeTimeParts(call, "formatToParts")
    let array = try runtime.makeArray([], prototype: runtime.currentRealm.arrayPrototype)
    _ = runtime.heap.root(.object(array))
    for (index, part) in parts.enumerated() {
      let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
      var fields = [("type", part.type.rawValue), ("value", part.value)]
      if let unit = part.unit { fields.append(("unit", unit.rawValue)) }
      for (name, value) in fields {
        try runtime.createDataPropertyOrThrow(
          object, runtime.heap.propertyKey(name), .string(runtime.heap.makeString(value)))
      }
      try runtime.createDataPropertyOrThrow(array, runtime.indexKey(index), .object(object))
    }
    return .object(array)
  }

  /// Intl.RelativeTimeFormat.prototype.resolvedOptions ( ), in Table 16's
  /// order.
  ///
  /// ECMA-402 section 18.3.5: <https://tc39.es/ecma402/#sec-Intl.RelativeTimeFormat.prototype.resolvedOptions>
  static func relativeTimeFormatResolvedOptions(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (locale, format) = try runtime.thisRelativeTimeFormat(call, "resolvedOptions")
    let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    _ = runtime.heap.root(.object(object))
    let options = [
      ("locale", locale), ("style", format.style.rawValue), ("numeric", format.numeric.rawValue),
      ("numberingSystem", format.numberingSystem),
    ]
    for (name, value) in options {
      try runtime.createDataPropertyOrThrow(
        object, runtime.heap.propertyKey(name), .string(runtime.heap.makeString(value)))
    }
    return .object(object)
  }
}
