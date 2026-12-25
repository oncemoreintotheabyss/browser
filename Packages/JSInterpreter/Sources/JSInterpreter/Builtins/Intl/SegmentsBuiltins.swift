import Intl
import JSHeap
import JSNumerics

/// %IntlSegmentsPrototype% and %IntlSegmentIteratorPrototype% (ECMA-402
/// sections 19.5 and 19.6). A Segments object keeps its string, whether it
/// splits words, and its segments as three slots each: start, end, and
/// whether the segment is word-like.
extension JSRuntime {
  mutating func installSegmentsPrototypes(_ context: inout RealmContext) {
    let segments = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(segments))
    context.realm.intrinsics[.intlSegmentsPrototype] = segments
    defineMethod(segments, "containing", 1, context, Self.segmentsContaining)
    defineMethod(segments, symbol: symbols.iterator, 0, context, Self.segmentsIterator)
    let iterator = heap.makeObject(prototype: context.realm.iteratorPrototype)
    _ = heap.makePersistentRoot(.object(iterator))
    context.realm.intrinsics[.intlSegmentIteratorPrototype] = iterator
    defineMethod(iterator, "next", 0, context, Self.segmentIteratorNext)
    defineToStringTag(iterator, "Segmenter String Iterator")
  }

  /// CreateSegmentsObject ( segmenter, string ).
  ///
  /// ECMA-402 section 19.5.1: <https://tc39.es/ecma402/#sec-createsegmentsobject>
  mutating func makeSegments(_ segmenter: Segmenter, _ string: JSString) -> JSObject {
    let units = Array(heap.codeUnits(of: string))
    var values: [JSValue] = [.string(string), .boolean(segmenter.granularity == .word)]
    for segment in segmenter.segments(of: units) {
      values += [
        .number(Double(segment.start)), .number(Double(segment.end)),
        .boolean(segment.isWordLike),
      ]
    }
    return makeObject(
      prototype: currentRealm[.intlSegmentsPrototype], slots: .intlSegments, values: values)
  }

  /// %IntlSegmentsPrototype%.containing ( index ): the segment holding the
  /// code unit at `index`, or undefined outside the string.
  ///
  /// ECMA-402 section 19.5.2.1: <https://tc39.es/ecma402/#sec-%intlsegmentsprototype%.containing>
  static func segmentsContaining(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard runtime.hasSlots(call.this, .intlSegments), let segments = call.this.object else {
      throw runtime.makeError(
        .typeError, "%Segments.prototype%.containing called on an incompatible receiver")
    }
    let index = toIntegerOrInfinity(try runtime.toNumber(runtime.argument(call, 0)))
    let values = runtime.heap.internalSlots(of: segments)?.values ?? []
    let count = (values.count - 2) / 3
    var low = 0
    var high = count
    while low < high {
      let middle = (low + high) / 2
      let start = values[2 + middle * 3].number ?? 0
      let end = values[3 + middle * 3].number ?? 0
      if index < start {
        high = middle
      } else if index >= end {
        low = middle + 1
      } else {
        return .object(try runtime.segmentData(values, ordinal: middle))
      }
    }
    return .undefined
  }

  /// CreateSegmentDataObject ( segmenter, string, startIndex, endIndex ) of
  /// a Segments object's segment.
  ///
  /// ECMA-402 section 19.7.1: <https://tc39.es/ecma402/#sec-createsegmentdataobject>
  mutating func segmentData(_ values: [JSValue], ordinal: Int) throws(JSThrow) -> JSObject {
    guard let string = values[0].string else {
      return heap.makeObject(prototype: currentRealm.objectPrototype)
    }
    let start = Int(values[2 + ordinal * 3].number ?? 0)
    let end = Int(values[3 + ordinal * 3].number ?? 0)
    let units = heap.codeUnits(of: string)
    let object = heap.makeObject(prototype: currentRealm.objectPrototype)
    _ = heap.root(.object(object))
    let segment = stringValue(units[start..<end])
    try createDataPropertyOrThrow(object, heap.propertyKey("segment"), segment)
    try createDataPropertyOrThrow(object, heap.propertyKey("index"), .number(Double(start)))
    try createDataPropertyOrThrow(object, heap.propertyKey("input"), .string(string))
    if values[1] == .true {
      try createDataPropertyOrThrow(
        object, heap.propertyKey("isWordLike"), values[4 + ordinal * 3])
    }
    return object
  }

  /// %IntlSegmentsPrototype% [ @@iterator ] ( ): a Segment Iterator from
  /// the first segment.
  ///
  /// ECMA-402 section 19.5.2.2: <https://tc39.es/ecma402/#sec-%intlsegmentsprototype%-%symbol.iterator%>
  static func segmentsIterator(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard runtime.hasSlots(call.this, .intlSegments) else {
      throw runtime.makeError(
        .typeError, "%Segments.prototype%[@@iterator] called on an incompatible receiver")
    }
    let iterator = runtime.makeObject(
      prototype: runtime.currentRealm[.intlSegmentIteratorPrototype], slots: .intlSegmentIterator,
      values: [call.this, .number(0)])
    return .object(iterator)
  }

  /// %IntlSegmentIteratorPrototype%.next ( ).
  ///
  /// ECMA-402 section 19.6.2.1: <https://tc39.es/ecma402/#sec-%intlsegmentiteratorprototype%.next>
  static func segmentIteratorNext(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard runtime.hasSlots(call.this, .intlSegmentIterator), let iterator = call.this.object,
      let slots = runtime.heap.internalSlots(of: iterator)?.values,
      let segments = slots[0].object
    else {
      throw runtime.makeError(
        .typeError, "%SegmentIterator.prototype%.next called on an incompatible receiver")
    }
    let values = runtime.heap.internalSlots(of: segments)?.values ?? []
    let ordinal = Int(slots[1].number ?? 0)
    guard ordinal < (values.count - 2) / 3 else {
      return .object(runtime.iteratorResult(.undefined, done: true))
    }
    runtime.heap.withInternalSlots(of: iterator) { $0.values[1] = .number(Double(ordinal + 1)) }
    let data = try runtime.segmentData(values, ordinal: ordinal)
    return .object(runtime.iteratorResult(.object(data), done: false))
  }
}
