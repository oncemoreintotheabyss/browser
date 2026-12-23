import JSHeap

/// Calendar identifiers. Without ECMA-402 the ISO 8601 calendar is the
/// only one available.
extension JSRuntime {
  /// ToTemporalCalendarIdentifier: the calendar of a Temporal object
  /// that has one, or the calendar a string names.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-totemporalcalendaridentifier>
  mutating func toTemporalCalendarIdentifier(_ value: JSValue) throws(JSThrow) -> String {
    if hasCalendar(value) { return "iso8601" }
    guard let string = value.string else {
      throw makeError(.typeError, "\(display(value)) is not a calendar")
    }
    let text = heap.repairedSwiftString(of: string)
    guard let identifier = Self.parseCalendarString(text) else {
      throw makeError(.rangeError, "\(text) is not a calendar identifier")
    }
    return try canonicalizeCalendar(identifier)
  }

  /// GetTemporalCalendarIdentifierWithISODefault: the calendar of a
  /// Temporal object, or of its `calendar` property, "iso8601" when that
  /// is undefined.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-gettemporalcalendaridentifierwithisodefault>
  mutating func calendarWithISODefault(_ item: JSObject) throws(JSThrow) -> String {
    if hasCalendar(.object(item)) { return "iso8601" }
    let calendar = try get(item, heap.propertyKey("calendar"), receiver: .object(item))
    if calendar.isUndefined { return "iso8601" }
    return try toTemporalCalendarIdentifier(calendar)
  }

  /// Whether `value` is a Temporal object with a [[Calendar]] slot.
  func hasCalendar(_ value: JSValue) -> Bool {
    let kinds: [InternalSlotKind] = [
      .temporalPlainDate, .temporalPlainDateTime, .temporalPlainMonthDay, .temporalPlainYearMonth,
      .temporalZonedDateTime,
    ]
    return kinds.contains { hasSlots(value, $0) }
  }

  /// CanonicalizeCalendar: the available calendar `identifier` names in
  /// any case, or a RangeError.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-canonicalizecalendar>
  mutating func canonicalizeCalendar(_ identifier: String) throws(JSThrow) -> String {
    let lowercased = String(
      decoding: identifier.utf8.map { $0 >= 0x41 && $0 <= 0x5A ? $0 + 0x20 : $0 }, as: UTF8.self)
    guard lowercased == "iso8601" else {
      throw makeError(.rangeError, "\(identifier) is not a supported calendar")
    }
    return lowercased
  }

  /// ParseTemporalCalendarString: the calendar annotation of an ISO
  /// 8601 string ("iso8601" when it has none), or a string that is a
  /// calendar identifier as it stands; nil for anything else.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-parsetemporalcalendarstring>
  static func parseCalendarString(_ text: String) -> String? {
    let goals: [ISODateTimeParse.Goal] = [.zonedDateTime, .dateTime, .instant]
    if let parsed = goals.lazy.compactMap({ ISODateTimeParse.parse(text, as: $0) }).first {
      return parsed.calendar ?? "iso8601"
    }
    let parsed =
      ISODateTimeParse.annotatedTime(text) ?? ISODateTimeParse.yearMonth(text)
      ?? ISODateTimeParse.monthDay(text)
    if let parsed {
      return parsed.calendar ?? "iso8601"
    }
    guard var scanner = ISOStringScanner(text), scanner.annotationValue() != nil,
      scanner.isAtEnd
    else { return nil }
    return text
  }
}
