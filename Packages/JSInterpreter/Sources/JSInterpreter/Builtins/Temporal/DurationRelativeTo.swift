import JSHeap

/// The relativeTo option of Duration's compare, round, and total.
extension JSRuntime {
  /// GetTemporalRelativeToOption for a plain date: nil when the option is
  /// absent, and the date of a PlainDate, a PlainDateTime, a property
  /// bag, or an ISO 8601 string otherwise. A relativeTo with a time zone,
  /// which needs ZonedDateTime (#854), throws an Error saying so.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-gettemporalrelativetooption>
  mutating func relativeToOption(_ options: JSObject?) throws(JSThrow) -> ISODate? {
    guard let options else { return nil }
    let value = try get(options, heap.propertyKey("relativeTo"), receiver: .object(options))
    if value.isUndefined { return nil }
    if let date = plainDate(of: value) ?? plainDateTime(of: value)?.date { return date }
    if zonedDateTime(of: value) != nil { throw makeError(.error, Self.zonedRelativeTo) }
    let date: ISODate
    if let object = value.object {
      _ = try calendarWithISODefault(object)
      let fields = try calendarFields(
        object, includesTime: true, zoneNames: ["offset", "timeZone"], isPartial: false)
      date = try isoDateTime(from: fields, isConstrained: true).date
      if fields.timeZone != nil { throw makeError(.error, Self.zonedRelativeTo) }
    } else {
      date = try relativeToDate(string: value)
    }
    guard date.isWithinLimits else { throw makeError(.rangeError, "relativeTo is out of range") }
    return date
  }

  /// The date of a relativeTo string: an ISO 8601 date or date-time,
  /// perhaps zoned.
  private mutating func relativeToDate(string value: JSValue) throws(JSThrow) -> ISODate {
    guard let string = value.string else {
      throw makeError(.typeError, "relativeTo must be an object or a string")
    }
    let text = heap.repairedSwiftString(of: string)
    let goals: [ISODateTimeParse.Goal] = [.zonedDateTime, .dateTime]
    guard let parsed = goals.lazy.compactMap({ ISODateTimeParse.parse(text, as: $0) }).first
    else { throw makeError(.rangeError, "\(text) is not an ISO 8601 date-time string") }
    if let annotation = parsed.timeZone {
      _ = try toTemporalTimeZone(stringValue(annotation.utf16))
    }
    _ = try canonicalizeCalendar(parsed.calendar ?? "iso8601")
    if parsed.timeZone != nil { throw makeError(.error, Self.zonedRelativeTo) }
    return parsed.date
  }

  /// The message of the Error a relativeTo with a time zone throws until
  /// ZonedDateTime exists.
  private static let zonedRelativeTo = "A relativeTo with a time zone is not supported yet"

  /// The date-time `duration` reaches from midnight at the start of
  /// `relativeTo`: its days and time as 24-hour days carried into the
  /// date, then its years, months, and weeks added in the calendar
  /// (the first steps of Duration's round and total with a plain
  /// relativeTo).
  mutating func target(of duration: DurationRecord, relativeTo: ISODate) throws(JSThrow)
    -> ISODateTime
  {
    let time = ISODateTime(date: relativeTo).adding(
      nanoseconds: duration.dayAndTimeNanoseconds ?? 0)
    var dateDuration = duration.calendarDuration
    dateDuration.days = time.date.epochDays - relativeTo.epochDays
    guard let date = relativeTo.adding(dateDuration, isConstrained: true) else {
      throw makeError(.rangeError, "The duration from relativeTo is out of range")
    }
    return ISODateTime(date: date, time: time.time)
  }

  /// DateDurationDays: the date duration's years, months, and weeks as
  /// days from `relativeTo`, plus its days.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-datedurationdays>
  mutating func days(of duration: DateDuration, relativeTo: ISODate) throws(JSThrow) -> Int128 {
    var yearsMonthsWeeks = duration
    yearsMonthsWeeks.days = 0
    if yearsMonthsWeeks == DateDuration() { return Int128(duration.days) }
    guard let later = relativeTo.adding(yearsMonthsWeeks, isConstrained: true) else {
      throw makeError(.rangeError, "The duration from relativeTo is out of range")
    }
    return Int128(duration.days + later.epochDays - relativeTo.epochDays)
  }
}
