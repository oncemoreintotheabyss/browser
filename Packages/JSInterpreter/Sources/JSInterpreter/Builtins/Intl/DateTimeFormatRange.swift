import Intl
import JSHeap

/// Intl.DateTimeFormat.prototype's `formatRange` and `formatRangeToParts`,
/// over the Intl package's PartitionDateTimeRangePattern.
extension JSRuntime {
  /// Intl.DateTimeFormat.prototype.formatRange ( startDate, endDate ).
  ///
  /// ECMA-402 section 11.3.5: <https://tc39.es/ecma402/#sec-intl.datetimeformat.prototype.formatRange>
  static func dateTimeFormatFormatRange(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let parts = try runtime.dateTimeRangeParts(call, "formatRange")
    return .string(runtime.heap.makeString(parts.map(\.value).joined()))
  }

  /// Intl.DateTimeFormat.prototype.formatRangeToParts ( startDate, endDate ).
  ///
  /// ECMA-402 section 11.3.6: <https://tc39.es/ecma402/#sec-Intl.DateTimeFormat.prototype.formatRangeToParts>
  static func dateTimeFormatFormatRangeToParts(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let parts = try runtime.dateTimeRangeParts(call, "formatRangeToParts")
    let array = try runtime.makeArray([], prototype: runtime.currentRealm.arrayPrototype)
    _ = runtime.heap.root(.object(array))
    for (index, part) in parts.enumerated() {
      let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
      let fields = [
        ("type", part.type.rawValue), ("value", part.value), ("source", part.source.rawValue),
      ]
      for (name, value) in fields {
        try runtime.createDataPropertyOrThrow(
          object, runtime.heap.propertyKey(name), .string(runtime.heap.makeString(value)))
      }
      try runtime.createDataPropertyOrThrow(array, runtime.indexKey(index), .object(object))
    }
    return .object(array)
  }

  /// The steps both methods share: the receiver checked, both dates read
  /// by ToDateTimeFormattable, and FormatDateTimeRange's choice between
  /// two Temporal objects of one kind and two time values.
  ///
  /// ECMA-402 section 11.5.9: <https://tc39.es/ecma402/#sec-formatdatetimerange>
  private mutating func dateTimeRangeParts(_ call: HostCall, _ method: String)
    throws(JSThrow) -> [DateTimeRangePart]
  {
    let (_, record) = try thisDateTimeFormat(call, method)
    let start = argument(call, 0)
    let end = argument(call, 1)
    if start.isUndefined || end.isUndefined {
      throw makeError(
        .typeError, "Intl.DateTimeFormat.prototype.\(method) needs a start and an end")
    }
    let startKind = temporalObjectKind(start)
    let startTime = startKind == nil ? try toNumber(start) : 0
    let endKind = temporalObjectKind(end)
    let endTime = endKind == nil ? try toNumber(end) : 0
    if startKind != nil || endKind != nil {
      guard startKind == endKind else {
        throw makeError(.typeError, "A range must start and end with the same kind of value")
      }
      return try temporalRangeParts(record, start, end)
    }
    let first = TimeValue.timeClip(startTime)
    let second = TimeValue.timeClip(endTime)
    guard !first.isNaN, !second.isNaN else { throw makeError(.rangeError, "Invalid time value") }
    return DateTimeFormat(record.options).rangeParts(fromEpochMilliseconds: first, to: second)
  }

  /// The kind of Temporal object IsTemporalObject accepts a value as, or
  /// nil for anything else.
  ///
  /// ECMA-402 with Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-istemporalobject>
  private func temporalObjectKind(_ value: JSValue) -> InternalSlotKind? {
    let kinds: [InternalSlotKind] = [
      .temporalInstant, .temporalPlainDate, .temporalPlainDateTime, .temporalPlainMonthDay,
      .temporalPlainTime, .temporalPlainYearMonth, .temporalZonedDateTime,
    ]
    return kinds.first { hasSlots(value, $0) }
  }

  /// A range of two Temporal objects of one kind, in that kind's format,
  /// after HandleDateTimeValue's checks of each.
  private mutating func temporalRangeParts(
    _ record: DateTimeFormatRecord, _ startValue: JSValue, _ endValue: JSValue
  ) throws(JSThrow) -> [DateTimeRangePart] {
    let calendar = record.options.calendar
    guard let start = try temporalFormattable(startValue, calendar: calendar),
      let end = try temporalFormattable(endValue, calendar: calendar)
    else { throw makeError(.typeError, "A range must start and end with Temporal objects") }
    guard let options = record.temporalOptions(start.kind) else {
      throw makeError(.typeError, "The format's options show nothing of this Temporal object")
    }
    return DateTimeFormat(options).rangeParts(
      fromEpochMilliseconds: start.epochMilliseconds, to: end.epochMilliseconds)
  }
}
