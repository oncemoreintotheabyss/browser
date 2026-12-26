import Intl
import JSHeap

/// Intl.DisplayNames (ECMA-402 section 12), over the Intl package's
/// DisplayNames.
extension JSRuntime {
  /// [[AvailableLocales]]: the host's locales, whose names Foundation has.
  static var displayNamesLocales: AvailableLocales { .system }

  mutating func installDisplayNamesBuiltins(_ context: inout RealmContext, on intl: JSObject) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.intlDisplayNamesPrototype] = prototype
    let constructor = defineConstructor(
      "DisplayNames", 2, prototype: prototype, context, on: intl, Self.displayNamesConstructor)
    defineMethod(constructor, "supportedLocalesOf", 1, context) { runtime, call throws(JSThrow) in
      try runtime.supportedLocales(Self.displayNamesLocales, call)
    }
    defineMethod(prototype, "of", 1, context, Self.displayNamesOf)
    defineMethod(prototype, "resolvedOptions", 0, context, Self.displayNamesResolvedOptions)
    defineToStringTag(prototype, "Intl.DisplayNames")
  }

  /// Intl.DisplayNames ( locales, options ).
  ///
  /// ECMA-402 section 12.1.1: <https://tc39.es/ecma402/#sec-Intl.DisplayNames>
  static func displayNamesConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Intl.DisplayNames requires 'new'")
    }
    let prototype = try runtime.prototype(from: call.newTarget) {
      $0[.intlDisplayNamesPrototype]
    }
    let displayNames = runtime.makeObject(prototype: prototype, slots: .intlDisplayNames)
    _ = runtime.heap.root(.object(displayNames))
    let requested = try runtime.canonicalizeLocaleList(runtime.argument(call, 0))
    let options = try runtime.temporalOptions(runtime.argument(call, 1))
    if let options { _ = runtime.heap.root(.object(options)) }
    _ = try runtime.stringOption(options, "localeMatcher", allowed: ["lookup", "best fit"])
    let resolved = displayNamesLocales.resolveLocale(
      requested, options: [:], relevantExtensionKeys: []
    ) { _, _ in [] }
    let styles = DisplayNamesStyle.allCases.map(\.rawValue)
    let style = try runtime.stringOption(options, "style", allowed: styles) ?? "long"
    let types = DisplayNamesType.allCases.map(\.rawValue)
    guard let type = try runtime.stringOption(options, "type", allowed: types) else {
      throw runtime.makeError(.typeError, "Intl.DisplayNames needs a type")
    }
    let fallback =
      try runtime.stringOption(options, "fallback", allowed: ["code", "none"]) ?? "code"
    let displays = DisplayNamesLanguageDisplay.allCases.map(\.rawValue)
    let languageDisplay =
      try runtime.stringOption(options, "languageDisplay", allowed: displays) ?? "dialect"
    let strings = [resolved.locale, resolved.dataLocale, style, type, fallback]
    var values = strings.map { JSValue.string(runtime.heap.makeString($0)) }
    values.append(
      type == "language" ? .string(runtime.heap.makeString(languageDisplay)) : .undefined)
    runtime.heap.withInternalSlots(of: displayNames) { $0.values = values }
    return .object(displayNames)
  }

  /// RequireInternalSlot(displayNames, [[InitializedDisplayNames]]): the
  /// locale, the Intl package's DisplayNames, and whether a code without a
  /// name falls back to itself.
  mutating func thisDisplayNames(_ call: HostCall, _ method: String)
    throws(JSThrow) -> DisplayNamesRecord
  {
    guard hasSlots(call.this, .intlDisplayNames), let object = call.this.object,
      let values = heap.internalSlots(of: object)?.values, values.count == 6
    else {
      throw makeError(
        .typeError, "Intl.DisplayNames.prototype.\(method) called on an incompatible receiver")
    }
    let strings = values.map { $0.string.map { heap.repairedSwiftString(of: $0) } }
    let names = DisplayNames(
      locale: strings[1] ?? "", style: DisplayNamesStyle(rawValue: strings[2] ?? "") ?? .long,
      type: DisplayNamesType(rawValue: strings[3] ?? "") ?? .language,
      languageDisplay: DisplayNamesLanguageDisplay(rawValue: strings[5] ?? "") ?? .dialect)
    return DisplayNamesRecord(
      locale: strings[0] ?? "", names: names, fallsBackToCode: strings[4] == "code")
  }

  /// Intl.DisplayNames.prototype.of ( code ).
  ///
  /// ECMA-402 section 12.3.3: <https://tc39.es/ecma402/#sec-Intl.DisplayNames.prototype.of>
  static func displayNamesOf(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let record = try runtime.thisDisplayNames(call, "of")
    let names = record.names
    let code = runtime.heap.repairedSwiftString(of: try runtime.toString(runtime.argument(call, 0)))
    guard let canonical = DisplayNames.canonicalCode(code, type: names.type) else {
      throw runtime.makeError(.rangeError, "\(code) is not a valid \(names.type.rawValue) code")
    }
    if let name = names.name(of: canonical) { return .string(runtime.heap.makeString(name)) }
    return record.fallsBackToCode ? .string(runtime.heap.makeString(canonical)) : .undefined
  }

  /// Intl.DisplayNames.prototype.resolvedOptions ( ), in Table 9's order.
  ///
  /// ECMA-402 section 12.3.4: <https://tc39.es/ecma402/#sec-Intl.DisplayNames.prototype.resolvedOptions>
  static func displayNamesResolvedOptions(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let record = try runtime.thisDisplayNames(call, "resolvedOptions")
    let names = record.names
    let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    _ = runtime.heap.root(.object(object))
    var options = [
      ("locale", record.locale), ("style", names.style.rawValue), ("type", names.type.rawValue),
      ("fallback", record.fallsBackToCode ? "code" : "none"),
    ]
    if names.type == .language {
      options.append(("languageDisplay", names.languageDisplay.rawValue))
    }
    for (name, value) in options {
      try runtime.createDataPropertyOrThrow(
        object, runtime.heap.propertyKey(name), .string(runtime.heap.makeString(value)))
    }
    return .object(object)
  }
}

/// The slots of an Intl.DisplayNames: [[Locale]], the Intl package's
/// DisplayNames, and whether [[Fallback]] is `code`.
struct DisplayNamesRecord {
  let locale: String
  let names: DisplayNames
  let fallsBackToCode: Bool
}
