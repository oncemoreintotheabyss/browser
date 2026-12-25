import Intl
import JSHeap

/// Intl.Locale (ECMA-402 section 14): a language tag in canonical form, and
/// its parts.
extension JSRuntime {
  mutating func installLocaleBuiltins(_ context: inout RealmContext, on intl: JSObject) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.intlLocalePrototype] = prototype
    defineConstructor("Locale", 1, prototype: prototype, context, on: intl, Self.localeConstructor)
    installLocaleAccessors(prototype, context)
    installLocaleInfoMethods(prototype, context)
    defineMethod(prototype, "maximize", 0, context, Self.localeMaximize)
    defineMethod(prototype, "minimize", 0, context, Self.localeMinimize)
    defineMethod(prototype, "toString", 0, context, Self.localeToString)
    defineToStringTag(prototype, "Intl.Locale")
  }

  /// Intl.Locale ( tag [ , options ] ).
  ///
  /// ECMA-402 section 14.1.1: <https://tc39.es/ecma402/#sec-Intl.Locale>
  static func localeConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Intl.Locale requires 'new'")
    }
    let prototype = try runtime.prototype(from: call.newTarget) { $0[.intlLocalePrototype] }
    let locale = runtime.makeObject(prototype: prototype, slots: .intlLocale)
    _ = runtime.heap.root(.object(locale))
    let tagArgument = runtime.argument(call, 0)
    guard tagArgument.isString || tagArgument.isObject else {
      throw runtime.makeError(.typeError, "The tag of an Intl.Locale must be a string or an object")
    }
    let tagString = try runtime.localeTagOrString(tagArgument)
    let options = try runtime.coerceOptionsToObject(runtime.argument(call, 1))
    guard let parsed = LanguageTag(parsing: tagString) else {
      throw runtime.makeError(.rangeError, "\(tagString) is not a structurally valid language tag")
    }
    var tag = parsed.canonicalized
    tag.identifier = try runtime.updatedLanguageIdentifier(tag.identifier, options)
    tag.unicodeExtension = try runtime.updatedUnicodeExtension(tag.unicodeExtension, options)
    runtime.setLocaleTag(tag.canonicalized, of: locale)
    return .object(locale)
  }

  /// A new Intl.Locale of the running realm for a tag in canonical form, as
  /// Construct(%Intl.Locale%, « tag ») makes one.
  mutating func makeLocale(_ tag: LanguageTag) -> JSObject {
    let locale = makeObject(prototype: currentRealm[.intlLocalePrototype], slots: .intlLocale)
    setLocaleTag(tag, of: locale)
    return locale
  }

  mutating func setLocaleTag(_ tag: LanguageTag, of locale: JSObject) {
    let string = JSValue.string(heap.makeString(tag.description))
    heap.withInternalSlots(of: locale) { $0.values = [string] }
  }

  /// The [[Locale]] of an Intl.Locale, or nil for anything else.
  func localeTag(of value: JSValue) -> String? {
    guard hasSlots(value, .intlLocale), let string = slotValue(of: value, .intlLocale)?.string
    else { return nil }
    return heap.repairedSwiftString(of: string)
  }

  /// The [[Locale]] of an Intl.Locale, else ToString of the value: how the
  /// constructor and CanonicalizeLocaleList read a tag.
  mutating func localeTagOrString(_ value: JSValue) throws(JSThrow) -> String {
    if let tag = localeTag(of: value) { return tag }
    return heap.repairedSwiftString(of: try toString(value))
  }

  /// RequireInternalSlot(loc, [[InitializedLocale]]): its [[Locale]],
  /// parsed.
  mutating func thisLocale(_ call: HostCall, _ method: String) throws(JSThrow) -> LanguageTag {
    guard let string = localeTag(of: call.this), let tag = LanguageTag(parsing: string) else {
      throw makeError(
        .typeError, "Intl.Locale.prototype.\(method) called on an incompatible receiver")
    }
    return tag
  }

  /// CoerceOptionsToObject ( options ): an empty object with no prototype
  /// for undefined.
  ///
  /// ECMA-402 section 9.2.11: <https://tc39.es/ecma402/#sec-coerceoptionstoobject>
  mutating func coerceOptionsToObject(_ options: JSValue) throws(JSThrow) -> JSObject {
    if options.isUndefined { return heap.makeObject(prototype: nil) }
    return try toObject(options)
  }

  /// Intl.Locale.prototype.maximize ( ).
  ///
  /// ECMA-402 section 14.3.3: <https://tc39.es/ecma402/#sec-Intl.Locale.prototype.maximize>
  static func localeMaximize(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    var tag = try runtime.thisLocale(call, "maximize")
    tag.identifier = tag.identifier.addingLikelySubtags
    return .object(runtime.makeLocale(tag.canonicalized))
  }

  /// Intl.Locale.prototype.minimize ( ).
  ///
  /// ECMA-402 section 14.3.4: <https://tc39.es/ecma402/#sec-Intl.Locale.prototype.minimize>
  static func localeMinimize(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    var tag = try runtime.thisLocale(call, "minimize")
    tag.identifier = tag.identifier.removingLikelySubtags
    return .object(runtime.makeLocale(tag.canonicalized))
  }

  /// Intl.Locale.prototype.toString ( ).
  ///
  /// ECMA-402 section 14.3.5: <https://tc39.es/ecma402/#sec-Intl.Locale.prototype.toString>
  static func localeToString(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let tag = try runtime.thisLocale(call, "toString")
    return .string(runtime.heap.makeString(tag.description))
  }
}
