import Intl
import JSHeap

/// Intl.Segmenter (ECMA-402 section 19), over the Intl package's
/// Segmenter.
extension JSRuntime {
  /// [[AvailableLocales]]: the host's locales, since every locale segments
  /// by UAX 29's rules at least.
  static var segmenterLocales: AvailableLocales { .system }

  mutating func installSegmenterBuiltins(_ context: inout RealmContext, on intl: JSObject) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.intlSegmenterPrototype] = prototype
    let constructor = defineConstructor(
      "Segmenter", 0, prototype: prototype, context, on: intl, Self.segmenterConstructor)
    defineMethod(constructor, "supportedLocalesOf", 1, context) { runtime, call throws(JSThrow) in
      try runtime.supportedLocales(Self.segmenterLocales, call)
    }
    defineMethod(prototype, "resolvedOptions", 0, context, Self.segmenterResolvedOptions)
    defineMethod(prototype, "segment", 1, context, Self.segmenterSegment)
    defineToStringTag(prototype, "Intl.Segmenter")
    installSegmentsPrototypes(&context)
  }

  /// Intl.Segmenter ( [ locales [ , options ] ] ).
  ///
  /// ECMA-402 section 19.1.1: <https://tc39.es/ecma402/#sec-intl.segmenter>
  static func segmenterConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor Intl.Segmenter requires 'new'")
    }
    let prototype = try runtime.prototype(from: call.newTarget) { $0[.intlSegmenterPrototype] }
    let segmenter = runtime.makeObject(prototype: prototype, slots: .intlSegmenter)
    _ = runtime.heap.root(.object(segmenter))
    let requested = try runtime.canonicalizeLocaleList(runtime.argument(call, 0))
    let options = try runtime.temporalOptions(runtime.argument(call, 1))
    if let options { _ = runtime.heap.root(.object(options)) }
    _ = try runtime.stringOption(options, "localeMatcher", allowed: ["lookup", "best fit"])
    let resolved = segmenterLocales.resolveLocale(
      requested, options: [:], relevantExtensionKeys: []
    ) { _, _ in [] }
    let granularities = SegmenterGranularity.allCases.map(\.rawValue)
    let granularity =
      try runtime.stringOption(options, "granularity", allowed: granularities) ?? "grapheme"
    let values = [resolved.locale, resolved.dataLocale, granularity]
      .map { JSValue.string(runtime.heap.makeString($0)) }
    runtime.heap.withInternalSlots(of: segmenter) { $0.values = values }
    return .object(segmenter)
  }

  /// The locale and the Intl package's Segmenter of an Intl.Segmenter, or
  /// nil for anything else.
  func segmenterRecord(of value: JSValue) -> (locale: String, segmenter: Segmenter)? {
    guard hasSlots(value, .intlSegmenter), let object = value.object,
      let values = heap.internalSlots(of: object)?.values, values.count == 3
    else { return nil }
    let strings = values.map { $0.string.map { heap.repairedSwiftString(of: $0) } ?? "" }
    let granularity = SegmenterGranularity(rawValue: strings[2]) ?? .grapheme
    return (strings[0], Segmenter(locale: strings[1], granularity: granularity))
  }

  /// RequireInternalSlot(segmenter, [[InitializedSegmenter]]).
  mutating func thisSegmenter(_ call: HostCall, _ method: String)
    throws(JSThrow) -> (locale: String, segmenter: Segmenter)
  {
    guard let record = segmenterRecord(of: call.this) else {
      throw makeError(
        .typeError, "Intl.Segmenter.prototype.\(method) called on an incompatible receiver")
    }
    return record
  }

  /// Intl.Segmenter.prototype.resolvedOptions ( ).
  ///
  /// ECMA-402 section 19.3.3: <https://tc39.es/ecma402/#sec-intl.segmenter.prototype.resolvedoptions>
  static func segmenterResolvedOptions(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (locale, segmenter) = try runtime.thisSegmenter(call, "resolvedOptions")
    let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    _ = runtime.heap.root(.object(object))
    for (name, value) in [("locale", locale), ("granularity", segmenter.granularity.rawValue)] {
      try runtime.createDataPropertyOrThrow(
        object, runtime.heap.propertyKey(name), .string(runtime.heap.makeString(value)))
    }
    return .object(object)
  }

  /// Intl.Segmenter.prototype.segment ( string ): a Segments object over
  /// the string, its segments found once.
  ///
  /// ECMA-402 section 19.3.4: <https://tc39.es/ecma402/#sec-intl.segmenter.prototype.segment>
  static func segmenterSegment(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (_, segmenter) = try runtime.thisSegmenter(call, "segment")
    let string = try runtime.toString(runtime.argument(call, 0))
    _ = runtime.heap.root(.string(string))
    return .object(runtime.makeSegments(segmenter, string))
  }
}
