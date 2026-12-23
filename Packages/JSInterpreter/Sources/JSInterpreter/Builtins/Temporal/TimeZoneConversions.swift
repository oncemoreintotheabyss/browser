import JSHeap

/// Reading a time zone from a script's value.
extension JSRuntime {
  /// ToTemporalTimeZoneIdentifier ( temporalTimeZoneLike ): a
  /// ZonedDateTime's time zone, or the one a string names.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-totemporaltimezoneidentifier>
  mutating func toTemporalTimeZone(_ value: JSValue) throws(JSThrow) -> TemporalTimeZone {
    if let zoned = zonedDateTime(of: value) { return zoned.timeZone }
    guard let string = value.string else {
      throw makeError(.typeError, "\(display(value)) is not a time zone string")
    }
    let text = heap.repairedSwiftString(of: string)
    guard let timeZone = TemporalTimeZone(string: text) else {
      throw makeError(.rangeError, "\(text) is not an available time zone")
    }
    return timeZone
  }
}

extension TemporalTimeZone {
  /// ParseTemporalTimeZoneString, then the zone it names: a time zone
  /// identifier on its own, or the time zone annotation, "Z", or UTC
  /// offset of an ISO 8601 date-time, time, year-month, or month-day
  /// string. Nil where the specification throws a RangeError.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-parsetemporaltimezonestring>
  init?(string: String) {
    if let timeZone = TemporalTimeZone(identifier: string) {
      self = timeZone
      return
    }
    let goals: [ISODateTimeParse.Goal] = [.zonedDateTime, .dateTime, .instant]
    let dateTime = goals.lazy.compactMap { ISODateTimeParse.parse(string, as: $0) }.first
    let other =
      ISODateTimeParse.annotatedTime(string) ?? ISODateTimeParse.yearMonth(string)
      ?? ISODateTimeParse.monthDay(string)
    guard let parsed = dateTime ?? other else { return nil }
    if let annotation = parsed.timeZone {
      self.init(identifier: annotation)
    } else if parsed.hasUTCDesignator {
      self = .named("UTC")
    } else if let offset = parsed.offset {
      self.init(identifier: offset.text)
    } else {
      return nil
    }
  }
}
