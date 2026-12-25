import Intl
import JSHeap

/// Intl.Collator (ECMA-402 section 10), over the Intl package's Collator.
extension JSRuntime {
  mutating func installCollatorBuiltins(_ context: inout RealmContext, on intl: JSObject) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.intlCollatorPrototype] = prototype
    let constructor = defineConstructor(
      "Collator", 0, prototype: prototype, context, on: intl, Self.collatorConstructor)
    defineMethod(constructor, "supportedLocalesOf", 1, context) { runtime, call throws(JSThrow) in
      try runtime.supportedLocales(Collator.availableLocales, call)
    }
    defineGetter(
      prototype, key: heap.propertyKey("compare"), name: "compare", context,
      Self.collatorCompareGetter)
    defineMethod(prototype, "resolvedOptions", 0, context, Self.collatorResolvedOptions)
    defineToStringTag(prototype, "Intl.Collator")
  }

  /// Intl.Collator ( [ locales [ , options ] ] ), called as a function too,
  /// as a new object.
  ///
  /// ECMA-402 section 10.1.1: <https://tc39.es/ecma402/#sec-intl.collator>
  static func collatorConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let newTarget = call.newTarget.isUndefined ? call.callee : call.newTarget
    let prototype = try runtime.prototype(from: newTarget) { $0[.intlCollatorPrototype] }
    let collator = runtime.makeObject(prototype: prototype, slots: .intlCollator)
    _ = runtime.heap.root(.object(collator))
    let record = try runtime.initializeCollator(
      locales: runtime.argument(call, 0), options: runtime.argument(call, 1))
    runtime.setCollatorRecord(record, of: collator)
    return .object(collator)
  }

  /// The constructor's steps from CanonicalizeLocaleList on, reading the
  /// options in the specification's order.
  mutating func initializeCollator(locales: JSValue, options value: JSValue)
    throws(JSThrow) -> CollatorRecord
  {
    let requested = try canonicalizeLocaleList(locales)
    let options = try coerceOptionsToObject(value)
    _ = heap.root(.object(options))
    let usage = try stringOption(options, "usage", allowed: ["sort", "search"]) ?? "sort"
    _ = try localeMatcherOption(options)
    var requestedValues: [String: String] = [:]
    if let collation = try typeOption(options, "collation", key: "co") {
      requestedValues["co"] = collation.value.joined(separator: "-")
    }
    if let numeric = try booleanOption(options, "numeric") {
      requestedValues["kn"] = String(numeric)
    }
    let caseFirsts = CollatorCaseFirst.allCases.map(\.rawValue)
    if let caseFirst = try stringOption(options, "caseFirst", allowed: caseFirsts) {
      requestedValues["kf"] = caseFirst
    }
    let resolved = Collator.availableLocales.resolveLocale(
      requested, options: requestedValues, relevantExtensionKeys: ["co", "kf", "kn"],
      localeData: Collator.localeData(locale:key:))
    let sensitivities = CollatorSensitivity.allCases.map(\.rawValue)
    let sensitivity = try stringOption(options, "sensitivity", allowed: sensitivities) ?? "variant"
    let ignorePunctuation =
      try booleanOption(options, "ignorePunctuation")
      ?? Collator.ignoresPunctuationByDefault(locale: resolved.dataLocale)
    let collatorOptions = CollatorOptions(
      locale: resolved.dataLocale, usage: CollatorUsage(rawValue: usage) ?? .sort,
      sensitivity: CollatorSensitivity(rawValue: sensitivity) ?? .variant,
      ignorePunctuation: ignorePunctuation, numeric: resolved.values["kn"] == "true",
      caseFirst: CollatorCaseFirst(rawValue: resolved.values["kf"] ?? "false") ?? .false,
      collation: resolved.values["co"] ?? "default")
    return CollatorRecord(locale: resolved.locale, options: collatorOptions)
  }

  /// GetOption ( options, property, boolean, empty, undefined ), with nil
  /// for undefined.
  ///
  /// ECMA-402 section 9.2.12: <https://tc39.es/ecma402/#sec-getoption>
  mutating func booleanOption(_ options: JSObject, _ name: String) throws(JSThrow) -> Bool? {
    let value = try get(options, heap.propertyKey(name), receiver: .object(options))
    if value.isUndefined { return nil }
    return toBoolean(value)
  }

  /// RequireInternalSlot(collator, [[InitializedCollator]]).
  mutating func thisCollator(_ call: HostCall, _ method: String)
    throws(JSThrow) -> (JSObject, CollatorRecord)
  {
    guard let record = collatorRecord(of: call.this), let object = call.this.object else {
      throw makeError(
        .typeError, "Intl.Collator.prototype.\(method) called on an incompatible receiver")
    }
    return (object, record)
  }
}
