import JSHeap

/// Which built-in's internal slots an object has, as JSHeap's
/// `InternalSlots.kind` numbers them. Alphabetized; the raw values are not
/// stored anywhere but the heap of a running agent, so they may change.
enum InternalSlotKind: UInt8 {
  /// The record Array.fromAsync's promise reactions share:
  /// `ArrayFromAsyncRecord.values`.
  case arrayFromAsync
  /// An Array Iterator: [[IteratedArrayLike]] in `values[0]` (`undefined`
  /// once done), [[ArrayLikeNextIndex]] in `values[1]`, and its kind in
  /// `values[2]` (0 keys, 1 values, 2 entries).
  case arrayIterator
  /// An AsyncDisposableStack: [[AsyncDisposableState]] in `values[0]` (true
  /// once disposed) and [[DisposeCapability]], a `disposeCapability`
  /// object, in `values[1]`.
  case asyncDisposableStack
  /// Where an async DisposeResources is between one Await and the next:
  /// `AsyncDisposeRecord.values`.
  case asyncDisposeResources
  /// An Async-from-Sync Iterator's [[SyncIteratorRecord]]: the iterator in
  /// `values[0]` and its `next` method in `values[1]`.
  case asyncFromSyncIterator
  /// An async function's record: its suspended frame, as a generator's
  /// (`GeneratorSlot` naming each value), and its promise.
  case asyncFunction
  /// An async generator: its suspended frame, as a generator's
  /// (`GeneratorSlot` naming each value), then [[AsyncGeneratorQueue]],
  /// `AsyncGeneratorRequest.width` values per request, oldest first.
  case asyncGenerator
  /// [[BigIntData]] in `values[0]`.
  case bigIntData
  /// [[BooleanData]] in `values[0]`.
  case booleanData
  /// A class constructor's [[Fields]]: an array of keys and initializers
  /// alternating, in `values[0]`.
  case classFields
  /// A DataView: [[ViewedArrayBuffer]] in `values[0]`, [[ByteOffset]] in
  /// `values[1]`, and [[ByteLength]] in `values[2]` (undefined when it
  /// tracks a resizable buffer's length).
  case dataView
  /// [[DateValue]] in `values[0]`: a time value, NaN for an invalid date.
  case dateValue
  /// A DisposableStack: [[DisposableState]] in `values[0]` (true once
  /// disposed) and [[DisposeCapability]], a `disposeCapability` object, in
  /// `values[1]`.
  case disposableStack
  /// The record the closure DisposableStack.prototype.adopt makes
  /// captures: the value in `values[0]` and onDispose in `values[1]`.
  case disposableStackAdopt
  /// A DisposeCapability Record's [[DisposableResourceStack]]: each
  /// DisposableResource Record as three values, [[ResourceValue]],
  /// [[DisposeMethod]], and [[Hint]] (true for async-dispose), oldest
  /// first.
  case disposeCapability
  /// What an `import()` goes on with: its promise in `values[0]` and the
  /// module's number in `values[1]`.
  case dynamicImport
  /// [[ErrorData]]: no values.
  case errorData
  /// [[FinalizationRegistry]]: [[CleanupCallback]] in `values[0]`, the
  /// cells in `weakCells`.
  case finalizationRegistry
  /// A generator: its suspended frame, `GeneratorSlot` naming each value.
  case generator
  /// An Intl.Collator: its slots as `CollatorRecord` stores them, then
  /// [[BoundCompare]].
  case intlCollator
  /// An Intl.DateTimeFormat: its slots as `DateTimeFormatRecord` stores
  /// them, then [[BoundFormat]].
  case intlDateTimeFormat
  /// An Intl.DisplayNames: [[Locale]], the data locale, [[Style]],
  /// [[Type]], [[Fallback]], and [[LanguageDisplay]] (undefined unless the
  /// type is `language`).
  case intlDisplayNames
  /// An Intl.DurationFormat: its slots as `DurationFormatRecord` stores
  /// them.
  case intlDurationFormat
  /// An Intl.ListFormat: [[Locale]], the data locale, [[Type]], and
  /// [[Style]], as strings.
  case intlListFormat
  /// An Intl.Locale: [[Locale]], its language tag in canonical form, in
  /// `values[0]`; the other slots are read from the tag's keywords.
  case intlLocale
  /// An Intl.NumberFormat: its slots as `NumberFormatRecord` stores them,
  /// then [[BoundFormat]].
  case intlNumberFormat
  /// An Intl.PluralRules: its slots as `PluralRulesRecord` stores them.
  case intlPluralRules
  /// An Intl.RelativeTimeFormat: [[Locale]], the data locale,
  /// [[NumberingSystem]], [[Style]], and [[Numeric]], as strings.
  case intlRelativeTimeFormat
  /// A Segment Iterator: its Segments object and the ordinal of the next
  /// segment.
  case intlSegmentIterator
  /// An Intl.Segmenter: [[Locale]], the data locale, and
  /// [[SegmenterGranularity]], as strings.
  case intlSegmenter
  /// A Segments object: its string, whether it splits words, then each
  /// segment's start, end, and whether it is word-like.
  case intlSegments
  /// [[IsRawJSON]] of an object JSON.rawJSON made: no values.
  case isRawJSON
  /// An Iterator Helper: `IteratorHelperRecord.values`.
  case iteratorHelper
  /// [[MapData]]: keys and values alternating in `values`, `.empty` for a
  /// deleted entry, and each live key's position in `positions`.
  case map
  /// A Map Iterator: the Map in `values[0]` (`undefined` once done), the
  /// next position in its entries in `values[1]`, and its kind in
  /// `values[2]` (0 keys, 1 values, 2 entries).
  case mapIterator
  /// The hidden handler of a module namespace: the module's number in
  /// `values[0]`, then its export names in order; each name is also a
  /// property holding its binding's import cell.
  case moduleNamespace
  /// [[NumberData]] in `values[0]`.
  case numberData
  /// An arguments object's [[ParameterMap]]: no values. A mapped arguments object's map is
  /// JSHeap's; an unmapped one's is undefined.
  case parameterMap
  /// A Private Name: its description in `values[0]`, what it names in
  /// `values[1]` (`PrivateElementKind`), a method or getter in `values[2]`
  /// and a setter in `values[3]`, and the objects that have the element as
  /// the keys of `ephemerons`, each with a field's value.
  case privateName
  /// A promise: `PromiseSlot` names each value.
  case promise
  /// The record a GetCapabilitiesExecutor function captures: [[Resolve]]
  /// in `values[0]` and [[Reject]] in `values[1]`.
  case promiseCapability
  /// The record a combinator's element functions share: `CombinatorSlot`
  /// names each value.
  case promiseCombinator
  /// The record one element's functions share: `CombinatorElementSlot`
  /// names each value.
  case promiseCombinatorElement
  /// The property keys of a keyed combinator's elements, in element order,
  /// as the values.
  case promiseCombinatorKeys
  /// The record Then Finally and Catch Finally functions share: onFinally
  /// in `values[0]` and the constructor in `values[1]`.
  case promiseFinally
  /// A promise job waiting in the queue: `PromiseJobKind` says what its
  /// values are.
  case promiseJob
  /// The record a promise's resolving functions share: [[Promise]] in
  /// `values[0]` and [[AlreadyResolved]] in `values[1]`.
  case promiseResolvingFunctions
  /// [[OriginalSource]] in `values[0]`, [[OriginalFlags]] in `values[1]`,
  /// [[RegExpMatcher]] as a position in the runtime's matcher table in
  /// `values[2]`, and Annex B's [[Realm]] (as a realm number) and
  /// [[LegacyFeaturesEnabled]] in `values[3]` and `values[4]`.
  case regExp
  /// %RegExp%'s legacy static properties: [[RegExpInput]],
  /// [[RegExpLastMatch]], [[RegExpLastParen]], [[RegExpLeftContext]],
  /// [[RegExpRightContext]], and [[RegExpParen1]] to [[RegExpParen9]], in
  /// `LegacyRegExpStatic` order; `.empty` once invalidated.
  case regExpLegacyStatics
  /// A RegExp String Iterator: [[IteratingRegExp]], [[IteratedString]],
  /// [[Global]], [[Unicode]], and [[Done]] in `values[0...4]`.
  case regExpStringIterator
  /// A Proxy Revocation Function's [[RevocableProxy]] in `values[0]`, null
  /// once it has revoked the proxy.
  case revocableProxy
  /// [[SetData]]: keys in `values`, `.empty` for a deleted one, and each
  /// live key's position in `positions`.
  case set
  /// A Set Iterator: as a Map Iterator, over a Set.
  case setIterator
  /// [[ShadowRealm]]: the number of its realm, in `values[0]`.
  case shadowRealm
  /// [[StringData]] in `values[0]`.
  case stringData
  /// A String Iterator: the string in `values[0]` (`undefined` once done)
  /// and the next code unit's position in `values[1]`.
  case stringIterator
  /// [[SymbolData]] in `values[0]`.
  case symbolData
  /// A Temporal.Duration: its ten fields, years first, as Numbers
  /// (`DurationRecord.values`).
  case temporalDuration
  /// A Temporal.Instant: its epoch nanoseconds, a BigInt, in `values[0]`.
  case temporalInstant
  /// A Temporal.PlainDate: its ISO year, month, and day, as Numbers, then
  /// its calendar's identifier, a String, in `values[3]`.
  case temporalPlainDate
  /// A Temporal.PlainDateTime: its ISO year, month, and day, then its
  /// hour to nanosecond, as Numbers, then its calendar's identifier, a
  /// String, in `values[9]`.
  case temporalPlainDateTime
  /// A Temporal.PlainMonthDay: its ISO reference year, then its month and
  /// day, as Numbers, then its calendar's identifier, a String, in
  /// `values[3]`.
  case temporalPlainMonthDay
  /// A Temporal.PlainTime: its hour, minute, second, millisecond,
  /// microsecond, and nanosecond, as Numbers (`TimeRecord.values`).
  case temporalPlainTime
  /// A Temporal.PlainYearMonth: its year and month, then its ISO
  /// reference day, as Numbers, then its calendar's identifier, a String,
  /// in `values[3]`.
  case temporalPlainYearMonth
  /// A Temporal.ZonedDateTime: its epoch nanoseconds, a BigInt, in
  /// `values[0]`, its time zone's identifier, a String, in `values[1]`,
  /// and its calendar's identifier, a String, in `values[2]`.
  case temporalZonedDateTime
  /// [[WeakMapData]]: the entries are `ephemerons`.
  case weakMap
  /// [[WeakRefTarget]]: the one key of `ephemerons`.
  case weakRef
  /// [[WeakSetData]]: the keys of `ephemerons`.
  case weakSet
  /// [[Iterated]] of a %WrapForValidIteratorPrototype% object: the
  /// iterator in `values[0]` and its `next` method in `values[1]`.
  case wrapForValidIterator
}

extension JSRuntime {
  /// A new ordinary object with internal slots of `kind`; an error's
  /// record the stack trace, leaving out the error constructor that is
  /// making it.
  mutating func makeObject(
    prototype: JSObject,
    slots kind: InternalSlotKind,
    values: [JSValue] = []
  ) -> JSObject {
    if kind == .errorData {
      return makeErrorObject(prototype: prototype, isMadeByConstructor: true)
    }
    let object = heap.makeObject(prototype: prototype)
    heap.setInternalSlots(InternalSlots(kind: kind.rawValue, values: values), of: object)
    return object
  }

  /// A new ordinary object with [[ErrorData]] and the stack trace. The
  /// innermost built-in is left out when it is the error constructor
  /// making the error, and kept when it is a built-in that makes one
  /// (`Promise.any`'s AggregateError, `dispose`'s SuppressedError).
  mutating func makeErrorObject(prototype: JSObject, isMadeByConstructor: Bool) -> JSObject {
    let object = heap.makeObject(prototype: prototype)
    let values = stackTraceSlots(isPending: false, isMadeByConstructor: isMadeByConstructor)
    heap.setInternalSlots(
      InternalSlots(kind: InternalSlotKind.errorData.rawValue, values: values), of: object)
    return object
  }

  /// Whether `value` is an object with internal slots of `kind`.
  func hasSlots(_ value: JSValue, _ kind: InternalSlotKind) -> Bool {
    guard let object = value.object else { return false }
    return heap.internalSlots(of: object)?.kind == kind.rawValue
  }

  /// The first value in the internal slots of `kind` of `value`, or nil if
  /// it is not an object with them: a wrapper's primitive.
  func slotValue(of value: JSValue, _ kind: InternalSlotKind) -> JSValue? {
    guard let object = value.object, let slots = heap.internalSlots(of: object),
      slots.kind == kind.rawValue
    else { return nil }
    return slots.values.first
  }

  /// GetPrototypeFromConstructor ( constructor, intrinsicDefaultProto ):
  /// `newTarget.prototype` if it is an object, else the intrinsic from the
  /// constructor's realm (GetFunctionRealm). A `newTarget` that is not an
  /// object, which the specification never passes, gets the running realm's.
  ///
  /// ECMA-262 section 10.1.14: <https://tc39.es/ecma262/#sec-getprototypefromconstructor>
  mutating func prototype(
    from newTarget: JSValue,
    default intrinsic: (Realm) -> JSObject
  ) throws(JSThrow) -> JSObject {
    guard let constructor = newTarget.object else { return intrinsic(currentRealm) }
    if let found = try get(constructor, keys.prototype, receiver: newTarget).object {
      return found
    }
    return intrinsic(realms[try functionRealm(of: constructor)])
  }
}
