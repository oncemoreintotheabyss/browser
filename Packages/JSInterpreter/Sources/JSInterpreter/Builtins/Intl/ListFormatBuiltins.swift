import Intl
import JSHeap

/// Intl.ListFormat (ECMA-402 section 13), over the Intl package's
/// ListFormat.
extension JSRuntime {
  /// [[AvailableLocales]]: the host's locales, since every locale has list
  /// patterns by falling back to CLDR's root.
  static var listFormatLocales: AvailableLocales { .system }

  mutating func installListFormatBuiltins(_ context: inout RealmContext, on intl: JSObject) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.intlListFormatPrototype] = prototype
    let constructor = defineConstructor(
      "ListFormat", 0, prototype: prototype, context, on: intl, Self.listFormatConstructor)
    defineMethod(constructor, "supportedLocalesOf", 1, context) { runtime, call throws(JSThrow) in
      try runtime.supportedLocales(Self.listFormatLocales, call)
    }
    defineMethod(prototype, "format", 1, context, Self.listFormatFormat)
    defineMethod(prototype, "formatToParts", 1, context, Self.listFormatFormatToParts)
    defineMethod(prototype, "resolvedOptions", 0, context, Self.listFormatResolvedOptions)
    defineToStringTag(prototype, "Intl.ListFormat")
  }

  /// Intl.ListFormat ( [ locales [ , options ] ] ).
  ///
  /// ECMA-402 section 13.1.1: <https://tc39.es/ecma402/#sec-Intl.ListFormat>
  static func listFormatConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Intl.ListFormat requires 'new'")
    }
    let prototype = try runtime.prototype(from: call.newTarget) { $0[.intlListFormatPrototype] }
    let listFormat = runtime.makeObject(prototype: prototype, slots: .intlListFormat)
    _ = runtime.heap.root(.object(listFormat))
    let requested = try runtime.canonicalizeLocaleList(runtime.argument(call, 0))
    let options = try runtime.temporalOptions(runtime.argument(call, 1))
    if let options { _ = runtime.heap.root(.object(options)) }
    _ = try runtime.stringOption(options, "localeMatcher", allowed: ["lookup", "best fit"])
    let resolved = listFormatLocales.resolveLocale(
      requested, options: [:], relevantExtensionKeys: []
    ) { _, _ in [] }
    let types = ListFormatType.allCases.map(\.rawValue)
    let type = try runtime.stringOption(options, "type", allowed: types) ?? "conjunction"
    let styles = ListFormatStyle.allCases.map(\.rawValue)
    let style = try runtime.stringOption(options, "style", allowed: styles) ?? "long"
    let values = [resolved.locale, resolved.dataLocale, type, style]
      .map { JSValue.string(runtime.heap.makeString($0)) }
    runtime.heap.withInternalSlots(of: listFormat) { $0.values = values }
    return .object(listFormat)
  }

  /// RequireInternalSlot(listFormat, [[InitializedListFormat]]): the locale
  /// and the Intl package's ListFormat.
  mutating func thisListFormat(_ call: HostCall, _ method: String)
    throws(JSThrow) -> (locale: String, format: ListFormat)
  {
    guard hasSlots(call.this, .intlListFormat), let object = call.this.object,
      let values = heap.internalSlots(of: object)?.values, values.count == 4
    else {
      throw makeError(
        .typeError, "Intl.ListFormat.prototype.\(method) called on an incompatible receiver")
    }
    let strings = values.map { $0.string.map { heap.repairedSwiftString(of: $0) } ?? "" }
    let format = ListFormat(
      locale: strings[1], type: ListFormatType(rawValue: strings[2]) ?? .conjunction,
      style: ListFormatStyle(rawValue: strings[3]) ?? .long)
    return (strings[0], format)
  }

  /// Intl.ListFormat.prototype.format ( list ).
  ///
  /// ECMA-402 section 13.3.3: <https://tc39.es/ecma402/#sec-Intl.ListFormat.prototype.format>
  static func listFormatFormat(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (_, format) = try runtime.thisListFormat(call, "format")
    let list = try runtime.stringListFromIterable(runtime.argument(call, 0))
    let text = format.parts(of: list).map(\.value).joined()
    return .string(runtime.heap.makeString(text))
  }

  /// Intl.ListFormat.prototype.formatToParts ( list ).
  ///
  /// ECMA-402 section 13.3.4: <https://tc39.es/ecma402/#sec-Intl.ListFormat.prototype.formatToParts>
  static func listFormatFormatToParts(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (_, format) = try runtime.thisListFormat(call, "formatToParts")
    let list = try runtime.stringListFromIterable(runtime.argument(call, 0))
    let array = try runtime.makeArray([], prototype: runtime.currentRealm.arrayPrototype)
    _ = runtime.heap.root(.object(array))
    for (index, part) in format.parts(of: list).enumerated() {
      let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
      try runtime.createDataPropertyOrThrow(
        object, runtime.heap.propertyKey("type"),
        .string(runtime.heap.makeString(part.type.rawValue)))
      try runtime.createDataPropertyOrThrow(
        object, runtime.heap.propertyKey("value"), .string(runtime.heap.makeString(part.value)))
      try runtime.createDataPropertyOrThrow(array, runtime.indexKey(index), .object(object))
    }
    return .object(array)
  }

  /// Intl.ListFormat.prototype.resolvedOptions ( ), in Table 11's order.
  ///
  /// ECMA-402 section 13.3.5: <https://tc39.es/ecma402/#sec-Intl.ListFormat.prototype.resolvedoptions>
  static func listFormatResolvedOptions(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (locale, format) = try runtime.thisListFormat(call, "resolvedOptions")
    let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    _ = runtime.heap.root(.object(object))
    let options = [
      ("locale", locale), ("type", format.type.rawValue), ("style", format.style.rawValue),
    ]
    for (name, value) in options {
      try runtime.createDataPropertyOrThrow(
        object, runtime.heap.propertyKey(name), .string(runtime.heap.makeString(value)))
    }
    return .object(object)
  }

  /// StringListFromIterable ( iterable ): the strings an iterable produces,
  /// with a TypeError, after closing the iterator, for anything else.
  ///
  /// ECMA-402 section 13.5.4: <https://tc39.es/ecma402/#sec-createstringlistfromiterable>
  mutating func stringListFromIterable(_ iterable: JSValue) throws(JSThrow) -> [String] {
    if iterable.isUndefined { return [] }
    var list: [String] = []
    try forEachValue(of: iterable) { runtime, value throws(JSThrow) in
      guard let string = value.string else {
        throw runtime.makeError(.typeError, "A list to format must hold only strings")
      }
      list.append(runtime.heap.repairedSwiftString(of: string))
    }
    return list
  }
}
