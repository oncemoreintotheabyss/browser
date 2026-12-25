import Intl
import JSHeap

/// Intl.DateTimeFormat.prototype's `format`, `formatToParts`, and
/// `resolvedOptions`.
extension JSRuntime {
  /// get Intl.DateTimeFormat.prototype.format: [[BoundFormat]], made the
  /// first time it is read.
  ///
  /// ECMA-402 section 11.3.3: <https://tc39.es/ecma402/#sec-intl.datetimeformat.prototype.format>
  static func dateTimeFormatFormatGetter(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (dateTimeFormat, _) = try runtime.thisDateTimeFormat(call, "format")
    let bound = runtime.boundDateTimeFormat(of: dateTimeFormat)
    if !bound.isUndefined { return bound }
    let function = runtime.makeClosure(
      .dateTimeFormatFunction, length: 1, data: .object(dateTimeFormat))
    runtime.setBoundDateTimeFormat(function, of: dateTimeFormat)
    return .object(function)
  }

  /// A DateTime Format Function: the DateTimeFormat it was made for formats
  /// its argument, or now.
  ///
  /// ECMA-402 section 11.5.4: <https://tc39.es/ecma402/#sec-datetime-format-functions>
  static func dateTimeFormatFunction(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let record = runtime.dateTimeFormatRecord(of: call.data) else { return .undefined }
    let parts = try runtime.formatDateTime(record, runtime.argument(call, 0))
    return .string(runtime.heap.makeString(parts.map(\.value).joined()))
  }

  /// PartitionDateTimePattern ( dateTimeFormat, x ) of a `format`
  /// argument: now when it is undefined, a Temporal object in its own
  /// format, else its Number, clipped, with a RangeError for a time out of
  /// range.
  ///
  /// ECMA-402 section 11.5.6: <https://tc39.es/ecma402/#sec-partitiondatetimepattern>
  mutating func formatDateTime(_ record: DateTimeFormatRecord, _ date: JSValue)
    throws(JSThrow) -> [DateTimeFormatPart]
  {
    if let temporal = try temporalFormattable(date, calendar: record.options.calendar) {
      return try formatTemporal(record, temporal)
    }
    let time = date.isUndefined ? Self.currentTime() : try toNumber(date)
    return try formatTimeValue(record, time)
  }

  /// The parts of a time value, clipped, with a RangeError for NaN.
  mutating func formatTimeValue(_ record: DateTimeFormatRecord, _ time: Double)
    throws(JSThrow) -> [DateTimeFormatPart]
  {
    let clipped = TimeValue.timeClip(time)
    guard !clipped.isNaN else { throw makeError(.rangeError, "Invalid time value") }
    return DateTimeFormat(record.options).parts(ofEpochMilliseconds: clipped)
  }

  /// Intl.DateTimeFormat.prototype.formatToParts ( date ).
  ///
  /// ECMA-402 section 11.3.4: <https://tc39.es/ecma402/#sec-Intl.DateTimeFormat.prototype.formatToParts>
  static func dateTimeFormatFormatToParts(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (_, record) = try runtime.thisDateTimeFormat(call, "formatToParts")
    let parts = try runtime.formatDateTime(record, runtime.argument(call, 0))
    let array = try runtime.makeArray([], prototype: runtime.currentRealm.arrayPrototype)
    _ = runtime.heap.root(.object(array))
    for (index, part) in parts.enumerated() {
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

  /// Intl.DateTimeFormat.prototype.resolvedOptions ( ), in Table 18's
  /// order: the hour cycle only where the pattern has hours, and the
  /// components only where there are no styles.
  ///
  /// ECMA-402 section 11.3.7: <https://tc39.es/ecma402/#sec-intl.datetimeformat.prototype.resolvedoptions>
  static func dateTimeFormatResolvedOptions(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let (_, record) = try runtime.thisDateTimeFormat(call, "resolvedOptions")
    let object = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    _ = runtime.heap.root(.object(object))
    for (name, value) in runtime.resolvedDateTimeFormatOptions(record) {
      try runtime.createDataPropertyOrThrow(object, runtime.heap.propertyKey(name), value)
    }
    return .object(object)
  }

  mutating func resolvedDateTimeFormatOptions(_ record: DateTimeFormatRecord)
    -> [(String, JSValue)]
  {
    let options = record.options
    let format = DateTimeFormat(options)
    var strings: [(String, String?)] = [
      ("locale", record.locale), ("calendar", options.calendar),
      ("numberingSystem", options.numberingSystem), ("timeZone", options.timeZone),
    ]
    let hourCycle = format.resolvedHourCycle
    strings.append(("hourCycle", hourCycle))
    var values = strings.compactMap { name, value in
      value.map { (name, JSValue.string(heap.makeString($0))) }
    }
    if let hourCycle {
      values.append(("hour12", hourCycle == "h11" || hourCycle == "h12" ? .true : .false))
    }
    if options.dateStyle == nil, options.timeStyle == nil {
      values += resolvedComponentValues(format.resolvedComponents)
    }
    let styles = [
      ("dateStyle", options.dateStyle?.rawValue), ("timeStyle", options.timeStyle?.rawValue),
    ]
    for case (let name, let style?) in styles {
      values.append((name, .string(heap.makeString(style))))
    }
    return values
  }

  /// The components a pattern shows, in Table 18's order.
  mutating func resolvedComponentValues(_ components: DateTimeComponents) -> [(String, JSValue)] {
    let strings: [(String, String?)] = [
      ("weekday", components.weekday), ("era", components.era), ("year", components.year),
      ("month", components.month), ("day", components.day), ("dayPeriod", components.dayPeriod),
      ("hour", components.hour), ("minute", components.minute), ("second", components.second),
    ]
    var values = strings.compactMap { name, value in
      value.map { (name, JSValue.string(heap.makeString($0))) }
    }
    if let digits = components.fractionalSecondDigits {
      values.append(("fractionalSecondDigits", .number(Double(digits))))
    }
    if let timeZoneName = components.timeZoneName {
      values.append(("timeZoneName", .string(heap.makeString(timeZoneName))))
    }
    return values
  }
}
