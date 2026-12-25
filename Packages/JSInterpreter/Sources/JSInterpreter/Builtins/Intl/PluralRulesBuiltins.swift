import Foundation
import Intl
import JSHeap
import JSNumerics

/// Intl.PluralRules (ECMA-402 section 17), over the Intl package's CLDR
/// plural rules and FormatNumericToString.
extension JSRuntime {
  /// [[AvailableLocales]]: the locales with plural rules of their own, with
  /// the host's locale, or its nearest available prefix, as the default.
  static let pluralRulesLocales: AvailableLocales = {
    let tags = PluralRules.locales
    let systemDefault = AvailableLocales.system.defaultLocale
    let defaultLocale =
      AvailableLocales(tags, defaultLocale: "en").bestAvailableLocale(systemDefault) ?? "en"
    return AvailableLocales(tags, defaultLocale: defaultLocale)
  }()

  mutating func installPluralRulesBuiltins(_ context: inout RealmContext, on intl: JSObject) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.intlPluralRulesPrototype] = prototype
    let constructor = defineConstructor(
      "PluralRules", 0, prototype: prototype, context, on: intl, Self.pluralRulesConstructor)
    defineMethod(constructor, "supportedLocalesOf", 1, context) { runtime, call throws(JSThrow) in
      try runtime.supportedLocales(Self.pluralRulesLocales, call)
    }
    defineMethod(prototype, "resolvedOptions", 0, context, Self.pluralRulesResolvedOptions)
    defineMethod(prototype, "select", 1, context, Self.pluralRulesSelect)
    defineMethod(prototype, "selectRange", 2, context, Self.pluralRulesSelectRange)
    defineToStringTag(prototype, "Intl.PluralRules")
  }

  /// Intl.PluralRules ( [ locales [ , options ] ] ).
  ///
  /// ECMA-402 section 17.1.1: <https://tc39.es/ecma402/#sec-intl.pluralrules>
  static func pluralRulesConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Intl.PluralRules requires 'new'")
    }
    let prototype = try runtime.prototype(from: call.newTarget) { $0[.intlPluralRulesPrototype] }
    let pluralRules = runtime.makeObject(prototype: prototype, slots: .intlPluralRules)
    _ = runtime.heap.root(.object(pluralRules))
    let requested = try runtime.canonicalizeLocaleList(runtime.argument(call, 0))
    let options = try runtime.coerceOptionsToObject(runtime.argument(call, 1))
    _ = runtime.heap.root(.object(options))
    _ = try runtime.localeMatcherOption(options)
    let type = try runtime.stringOption(options, "type", allowed: ["cardinal", "ordinal"])
    let notations = ["standard", "scientific", "engineering", "compact"]
    let notation = try runtime.stringOption(options, "notation", allowed: notations) ?? "standard"
    let compactDisplay =
      try runtime.stringOption(options, "compactDisplay", allowed: ["short", "long"]) ?? "short"
    let digitSlots = try runtime.setNumberFormatDigitOptions(
      options, minimumFractionDefault: 0, maximumFractionDefault: 3, notation: notation)
    let resolved = pluralRulesLocales.resolveLocale(
      requested, options: [:], relevantExtensionKeys: []
    ) { _, _ in [] }
    let record = PluralRulesRecord(
      locale: resolved.locale, type: PluralRuleType(rawValue: type ?? "cardinal") ?? .cardinal,
      notation: notation, compactDisplay: compactDisplay, digitSlots: digitSlots)
    runtime.setPluralRulesRecord(record, of: pluralRules)
    return .object(pluralRules)
  }

  /// RequireInternalSlot(pluralRules, [[InitializedPluralRules]]).
  mutating func thisPluralRules(_ call: HostCall, _ method: String)
    throws(JSThrow) -> PluralRulesRecord
  {
    guard let record = pluralRulesRecord(of: call.this) else {
      throw makeError(
        .typeError, "Intl.PluralRules.prototype.\(method) called on an incompatible receiver")
    }
    return record
  }

  /// Intl.PluralRules.prototype.select ( value ).
  ///
  /// ECMA-402 section 17.3.3: <https://tc39.es/ecma402/#sec-intl.pluralrules.prototype.select>
  static func pluralRulesSelect(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let record = try runtime.thisPluralRules(call, "select")
    let number = try runtime.toNumber(runtime.argument(call, 0))
    return .string(runtime.heap.makeString(Self.resolvePlural(record, number).category))
  }

  /// Intl.PluralRules.prototype.selectRange ( start, end ): the category of
  /// the end of the range, or of the start when both format alike.
  ///
  /// ECMA-402 section 17.3.4: <https://tc39.es/ecma402/#sec-intl.pluralrules.prototype.selectrange>
  static func pluralRulesSelectRange(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let record = try runtime.thisPluralRules(call, "selectRange")
    let start = runtime.argument(call, 0)
    let end = runtime.argument(call, 1)
    if start.isUndefined || end.isUndefined {
      throw runtime.makeError(.typeError, "selectRange needs a start and an end")
    }
    let startNumber = try runtime.toNumber(start)
    let endNumber = try runtime.toNumber(end)
    if startNumber.isNaN || endNumber.isNaN {
      throw runtime.makeError(.rangeError, "selectRange's start and end must be numbers")
    }
    let startPlural = Self.resolvePlural(record, startNumber)
    let endPlural = Self.resolvePlural(record, endNumber)
    let category =
      startPlural.formatted == endPlural.formatted ? startPlural.category : endPlural.category
    return .string(runtime.heap.makeString(category))
  }

  /// ResolvePlural ( pluralRules, n ): the category and the formatted
  /// digits, with the exponent the notation writes as the `c` operand.
  ///
  /// ECMA-402 section 17.5.2: <https://tc39.es/ecma402/#sec-resolveplural>
  static func resolvePlural(_ record: PluralRulesRecord, _ number: Double) -> (
    category: String, formatted: String
  ) {
    guard number.isFinite else { return ("other", "") }
    let exponent = notationExponent(number, notation: record.notation)
    guard let value = scaledDecimal(numberToString(number), exponent: exponent) else {
      return ("other", "")
    }
    let digits = formatNumericToString(value, record.digitSlots.digits).formatted
    let formatted = exponent == 0 ? digits : digits + "c\(exponent)"
    guard let operands = PluralOperands(formatted: formatted) else { return ("other", formatted) }
    let category = PluralRules.select(locale: record.locale, type: record.type, operands: operands)
    return (category, formatted)
  }

  /// The exponent a notation shows a number with: its magnitude for
  /// scientific, a multiple of three for engineering, and thousands up to
  /// trillions for compact.
  static func notationExponent(_ number: Double, notation: String) -> Int {
    guard number != 0, notation != "standard" else { return 0 }
    let size = abs(number)
    var magnitude = Int(log10(size).rounded(.down))
    if pow(10, Double(magnitude)) > size {
      magnitude -= 1
    } else if pow(10, Double(magnitude + 1)) <= size {
      magnitude += 1
    }
    let thousands = Int((Double(magnitude) / 3).rounded(.down)) * 3
    switch notation {
    case "scientific": return magnitude
    case "engineering": return thousands
    default: return min(max(thousands, 0), 12)
    }
  }

  /// The decimal a Number::toString string writes, divided by
  /// `10^exponent`.
  static func scaledDecimal(_ text: String, exponent: Int) -> DecimalValue? {
    guard exponent != 0 else { return DecimalValue(parsing: text) }
    let parts = text.split(separator: "e", maxSplits: 1)
    let power = (parts.count == 2 ? Int(parts[1]) ?? 0 : 0) - exponent
    return DecimalValue(parsing: "\(parts[0])e\(power)")
  }

  /// Intl.PluralRules.prototype.resolvedOptions ( ).
  ///
  /// ECMA-402 section 17.3.5: <https://tc39.es/ecma402/#sec-intl.pluralrules.prototype.resolvedoptions>
  static func pluralRulesResolvedOptions(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let record = try runtime.thisPluralRules(call, "resolvedOptions")
    let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    _ = runtime.heap.root(.object(object))
    let categories = PluralRules.categories(locale: record.locale, type: record.type)
    let categoryArray = try runtime.makeArray(
      categories.map { JSValue.string(runtime.heap.makeString($0)) },
      prototype: runtime.currentRealm.arrayPrototype)
    _ = runtime.heap.root(.object(categoryArray))
    for (name, value) in runtime.resolvedPluralRulesOptions(record, categories: categoryArray) {
      try runtime.createDataPropertyOrThrow(object, runtime.heap.propertyKey(name), value)
    }
    return .object(object)
  }

  /// The resolved options in Table 30's order, without the slots left
  /// undefined.
  mutating func resolvedPluralRulesOptions(_ record: PluralRulesRecord, categories: JSObject)
    -> [(String, JSValue)]
  {
    let digits = record.digitSlots.digits
    let fraction = record.digitSlots.hasFractionDigits
    let significant = record.digitSlots.hasSignificantDigits
    var options: [(String, JSValue)] = [
      ("locale", .string(heap.makeString(record.locale))),
      ("type", .string(heap.makeString(record.type.rawValue))),
      ("notation", .string(heap.makeString(record.notation))),
    ]
    if record.notation == "compact" {
      options.append(("compactDisplay", .string(heap.makeString(record.compactDisplay))))
    }
    options.append(("minimumIntegerDigits", .number(Double(digits.minimumIntegerDigits))))
    if fraction {
      options.append(("minimumFractionDigits", .number(Double(digits.minimumFractionDigits))))
      options.append(("maximumFractionDigits", .number(Double(digits.maximumFractionDigits))))
    }
    if significant {
      options.append(("minimumSignificantDigits", .number(Double(digits.minimumSignificantDigits))))
      options.append(("maximumSignificantDigits", .number(Double(digits.maximumSignificantDigits))))
    }
    options.append(("pluralCategories", .object(categories)))
    options.append(("roundingIncrement", .number(Double(digits.roundingIncrement))))
    options.append(("roundingMode", .string(heap.makeString(digits.roundingMode.rawValue))))
    options.append(
      ("roundingPriority", .string(heap.makeString(record.digitSlots.roundingPriority))))
    options.append(
      ("trailingZeroDisplay", .string(heap.makeString(digits.trailingZeroDisplay.rawValue))))
    return options
  }
}
