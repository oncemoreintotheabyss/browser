import Intl
import JSHeap

/// The Intl object (ECMA-402 section 8), whose algorithms are the Intl
/// package's.
extension JSRuntime {
  mutating func installIntlBuiltins(_ context: inout RealmContext) {
    let intl = heap.makeObject(prototype: context.realm.objectPrototype)
    defineBuiltinProperty(context.realm.globalObject, heap.propertyKey("Intl"), .object(intl))
    defineToStringTag(intl, "Intl")
    defineMethod(intl, "getCanonicalLocales", 1, context, Self.intlGetCanonicalLocales)
    defineMethod(intl, "supportedValuesOf", 1, context, Self.intlSupportedValuesOf)
    installCollatorBuiltins(&context, on: intl)
    installDateTimeFormatBuiltins(&context, on: intl)
    installDisplayNamesBuiltins(&context, on: intl)
    installDurationFormatBuiltins(&context, on: intl)
    installListFormatBuiltins(&context, on: intl)
    installLocaleBuiltins(&context, on: intl)
    installNumberFormatBuiltins(&context, on: intl)
    installPluralRulesBuiltins(&context, on: intl)
    installRelativeTimeFormatBuiltins(&context, on: intl)
    installSegmenterBuiltins(&context, on: intl)
  }

  /// Intl.getCanonicalLocales ( locales ), ECMA-402 section 8.3.1.
  static func intlGetCanonicalLocales(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let locales = try runtime.canonicalizeLocaleList(runtime.argument(call, 0))
    let elements = locales.map { JSValue.string(runtime.heap.makeString($0)) }
    return .object(try runtime.makeArray(elements, prototype: runtime.currentRealm.arrayPrototype))
  }

  /// CanonicalizeLocaleList ( locales ), ECMA-402 section 9.2.1: each
  /// language tag in canonical form, once, in order.
  mutating func canonicalizeLocaleList(_ locales: JSValue) throws(JSThrow) -> [String] {
    if locales.isUndefined { return [] }
    let object =
      locales.isString || hasSlots(locales, .intlLocale)
      ? try makeArray([locales], prototype: currentRealm.arrayPrototype) : try toObject(locales)
    _ = heap.root(.object(object))
    let length = try lengthOfArrayLike(object)
    var seen: [String] = []
    for index in 0..<length {
      try countStep()
      let key = indexKey(index)
      guard try hasProperty(object, key) else { continue }
      let value = try get(object, key, receiver: .object(object))
      guard value.isString || value.isObject else {
        throw makeError(.typeError, "a locale must be a string or an object")
      }
      let tag = try localeTagOrString(value)
      guard let parsed = LanguageTag(parsing: tag) else {
        throw makeError(.rangeError, "\(tag) is not a structurally valid language tag")
      }
      let canonical = parsed.canonicalized.description
      if !seen.contains(canonical) {
        seen.append(canonical)
      }
    }
    return seen
  }
}
