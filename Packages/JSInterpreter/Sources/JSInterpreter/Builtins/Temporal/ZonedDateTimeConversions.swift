import JSHeap

/// Temporal.ZonedDateTime's static methods, ToTemporalZonedDateTime, and
/// the prototype's equals.
extension JSRuntime {
  /// Temporal.ZonedDateTime.from ( item [ , options ] ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.from>
  static func zonedDateTimeFrom(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let zoned = try runtime.toTemporalZonedDateTime(
      runtime.argument(call, 0), options: runtime.argument(call, 1))
    return .object(try runtime.makeZonedDateTime(zoned))
  }

  /// Temporal.ZonedDateTime.compare ( one, two ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.compare>
  static func zonedDateTimeCompare(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let one = try runtime.toTemporalZonedDateTime(runtime.argument(call, 0), options: .undefined)
    let two = try runtime.toTemporalZonedDateTime(runtime.argument(call, 1), options: .undefined)
    let difference = one.epochNanoseconds - two.epochNanoseconds
    return .number(Double(difference.signum()))
  }

  /// Temporal.ZonedDateTime.prototype.equals ( other ).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal.zoneddatetime.prototype.equals>
  static func zonedDateTimeEquals(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let zoned = try runtime.thisZonedDateTime(call, "equals")
    let other = try runtime.toTemporalZonedDateTime(runtime.argument(call, 0), options: .undefined)
    return .boolean(zoned == other)
  }

  /// ToTemporalZonedDateTime ( item [ , options ] ): a ZonedDateTime's
  /// exact time and zone, or the exact time a property bag's or an ISO
  /// 8601 string's wall-clock time and offset give in its time zone.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-totemporalzoneddatetime>
  mutating func toTemporalZonedDateTime(_ item: JSValue, options: JSValue) throws(JSThrow)
    -> ZonedDateTime
  {
    if let zoned = zonedDateTime(of: item) {
      let resolved = try temporalOptions(options)
      _ = try disambiguationOption(resolved)
      _ = try offsetOption(resolved, fallback: .reject)
      _ = try overflowOption(resolved)
      return zoned
    }
    if let object = item.object { return try zonedDateTime(fromFields: object, options: options) }
    guard let string = item.string else {
      throw makeError(.typeError, "\(display(item)) is not a ZonedDateTime or a string")
    }
    return try zonedDateTime(fromString: heap.repairedSwiftString(of: string), options: options)
  }

  /// ToTemporalZonedDateTime for a property bag.
  private mutating func zonedDateTime(fromFields object: JSObject, options: JSValue)
    throws(JSThrow) -> ZonedDateTime
  {
    _ = try calendarWithISODefault(object)
    let fields = try calendarFields(
      object, includesTime: true, zoneNames: ["offset", "timeZone"], requiresTimeZone: true,
      isPartial: false)
    guard let timeZone = fields.timeZone else {
      throw makeError(.typeError, "timeZone is required")
    }
    let behaviour = Self.offsetBehaviour(fields.offset)
    let resolved = try temporalOptions(options)
    let disambiguation = try disambiguationOption(resolved)
    let offset = try offsetOption(resolved, fallback: .reject)
    let isConstrained = try overflowOption(resolved)
    let dateTime = try isoDateTime(from: fields, isConstrained: isConstrained)
    let nanoseconds = try interpretISODateTimeOffset(
      dateTime.date, dateTime.time, behaviour, timeZone, disambiguation, offset,
      matchesMinutes: false)
    return ZonedDateTime(epochNanoseconds: nanoseconds, timeZone: timeZone)
  }

  /// ToTemporalZonedDateTime for a string, which must name a time zone.
  private mutating func zonedDateTime(fromString text: String, options: JSValue)
    throws(JSThrow) -> ZonedDateTime
  {
    guard let parsed = ISODateTimeParse.parse(text, as: .zonedDateTime),
      let annotation = parsed.timeZone
    else { throw makeError(.rangeError, "\(text) is not an ISO 8601 zoned date-time string") }
    guard let timeZone = TemporalTimeZone(identifier: annotation) else {
      throw makeError(.rangeError, "\(annotation) is not an available time zone")
    }
    _ = try canonicalizeCalendar(parsed.calendar ?? "iso8601")
    let behaviour: OffsetBehaviour =
      parsed.hasUTCDesignator ? .exact : Self.offsetBehaviour(parsed.offset?.text)
    let matchesMinutes = !(parsed.offset.map(Self.hasSubMinutePrecision) ?? false)
    let resolved = try temporalOptions(options)
    let disambiguation = try disambiguationOption(resolved)
    let offset = try offsetOption(resolved, fallback: .reject)
    _ = try overflowOption(resolved)
    let nanoseconds = try interpretISODateTimeOffset(
      parsed.date, parsed.time, behaviour, timeZone, disambiguation, offset,
      matchesMinutes: matchesMinutes)
    return ZonedDateTime(epochNanoseconds: nanoseconds, timeZone: timeZone)
  }

  /// The offset behaviour of an offset string, or of none.
  private static func offsetBehaviour(_ offset: String?) -> OffsetBehaviour {
    guard let offset, var scanner = ISOStringScanner(offset),
      let parsed = scanner.utcOffset(subMinutePrecision: true)
    else { return .wall }
    return .option(parsed.nanoseconds)
  }

  /// Whether a UTC offset was written with seconds.
  private static func hasSubMinutePrecision(_ offset: UTCOffset) -> Bool {
    offset.text.utf8.filter(ISOStringScanner.isDigit).count > 4
  }
}
