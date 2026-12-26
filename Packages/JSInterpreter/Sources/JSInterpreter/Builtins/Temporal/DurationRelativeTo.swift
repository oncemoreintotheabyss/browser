import JSHeap

/// What Duration's relativeTo option holds: a plain date in its calendar,
/// or an exact time in a time zone.
enum RelativeTo {
  case plain(ISODate, calendar: String)
  case zoned(ZonedDateTime)
}

/// The relativeTo option of Duration's compare, round, and total.
extension JSRuntime {
  /// GetTemporalRelativeToOption: nil when the option is absent; the
  /// date of a PlainDate, a PlainDateTime, or a property bag or ISO 8601
  /// string without a time zone; and a ZonedDateTime, or the exact time
  /// a property bag or string with a time zone gives.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-gettemporalrelativetooption>
  mutating func relativeToOption(_ options: JSObject?) throws(JSThrow) -> RelativeTo? {
    guard let options else { return nil }
    let value = try get(options, heap.propertyKey("relativeTo"), receiver: .object(options))
    if value.isUndefined { return nil }
    if let zoned = zonedDateTime(of: value) { return .zoned(zoned) }
    if let date = plainDate(of: value) ?? plainDateTime(of: value)?.date {
      return .plain(date, calendar: calendarID(of: value))
    }
    let parsed: ParsedRelativeTo
    if let object = value.object {
      let calendar = try calendarWithISODefault(object)
      let fields = try calendarFields(
        object, calendar: calendar, includesTime: true, zoneNames: ["offset", "timeZone"],
        isPartial: false)
      let dateTime = try isoDateTime(from: fields, calendar: calendar, isConstrained: true)
      parsed = ParsedRelativeTo(
        date: dateTime.date, time: dateTime.time, timeZone: fields.timeZone,
        resolution: OffsetResolution(behaviour: Self.offsetBehaviour(fields.offset)),
        calendar: calendar)
    } else {
      parsed = try relativeTo(string: value)
    }
    guard let timeZone = parsed.timeZone else {
      guard parsed.date.isWithinLimits else {
        throw makeError(.rangeError, "relativeTo is out of range")
      }
      return .plain(parsed.date, calendar: parsed.calendar)
    }
    let nanoseconds = try interpretISODateTimeOffset(
      parsed.date, parsed.time, in: timeZone, parsed.resolution)
    guard EpochNanoseconds.isValid(nanoseconds) else {
      throw makeError(.rangeError, "relativeTo is out of range")
    }
    return .zoned(
      ZonedDateTime(epochNanoseconds: nanoseconds, timeZone: timeZone, calendar: parsed.calendar))
  }

  /// What a relativeTo property bag or string gives before it becomes a
  /// date or an exact time.
  private struct ParsedRelativeTo {
    var date: ISODate
    /// The time of day, or nil for the start of the day.
    var time: TimeRecord?
    var timeZone: TemporalTimeZone?
    var resolution: OffsetResolution
    var calendar = "iso8601"
  }

  /// A relativeTo string: an ISO 8601 date or date-time, perhaps zoned.
  private mutating func relativeTo(string value: JSValue) throws(JSThrow) -> ParsedRelativeTo {
    guard let string = value.string else {
      throw makeError(.typeError, "relativeTo must be an object or a string")
    }
    let text = heap.repairedSwiftString(of: string)
    let goals: [ISODateTimeParse.Goal] = [.zonedDateTime, .dateTime]
    guard let parsed = goals.lazy.compactMap({ ISODateTimeParse.parse(text, as: $0) }).first
    else { throw makeError(.rangeError, "\(text) is not an ISO 8601 date-time string") }
    var result = ParsedRelativeTo(
      date: parsed.date, time: parsed.time ?? TimeRecord(), timeZone: nil,
      resolution: OffsetResolution(behaviour: .wall))
    if let annotation = parsed.timeZone {
      result.timeZone = try toTemporalTimeZone(stringValue(annotation.utf16))
      result.time = parsed.time
      result.resolution.behaviour =
        parsed.hasUTCDesignator ? .exact : Self.offsetBehaviour(parsed.offset?.text)
      result.resolution.matchesMinutes =
        !(parsed.offset.map(Self.hasSubMinutePrecision) ?? false)
    }
    result.calendar = try canonicalizeCalendar(parsed.calendar ?? "iso8601")
    return result
  }

  /// The date-time `duration` reaches from midnight at the start of
  /// `relativeTo`: its days and time as 24-hour days carried into the
  /// date, then its years, months, and weeks added in the calendar
  /// (the first steps of Duration's round and total with a plain
  /// relativeTo).
  mutating func target(of duration: DurationRecord, relativeTo: ISODate, calendar: String)
    throws(JSThrow) -> ISODateTime
  {
    let time = ISODateTime(date: relativeTo).adding(
      nanoseconds: duration.dayAndTimeNanoseconds ?? 0)
    var dateDuration = duration.calendarDuration
    dateDuration.days = time.date.epochDays - relativeTo.epochDays
    guard let date = relativeTo.adding(dateDuration, isConstrained: true, calendar: calendar)
    else {
      throw makeError(.rangeError, "The duration from relativeTo is out of range")
    }
    return ISODateTime(date: date, time: time.time)
  }

  /// DateDurationDays: the date duration's years, months, and weeks as
  /// days from `relativeTo`, plus its days.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-datedurationdays>
  mutating func days(of duration: DateDuration, relativeTo: ISODate, calendar: String)
    throws(JSThrow) -> Int128
  {
    var yearsMonthsWeeks = duration
    yearsMonthsWeeks.days = 0
    if yearsMonthsWeeks == DateDuration() { return Int128(duration.days) }
    guard let later = relativeTo.adding(yearsMonthsWeeks, isConstrained: true, calendar: calendar)
    else {
      throw makeError(.rangeError, "The duration from relativeTo is out of range")
    }
    return Int128(duration.days + later.epochDays - relativeTo.epochDays)
  }
}
