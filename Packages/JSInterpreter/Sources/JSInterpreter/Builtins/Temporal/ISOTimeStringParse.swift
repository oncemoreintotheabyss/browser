extension ISODateTimeParse {
  /// ParseTemporalTimeString: the time of a TemporalTimeString, a date
  /// and time or a time alone, or nil where the specification throws a
  /// RangeError. Neither form may have "Z".
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-parsetemporaltimestring>
  static func time(_ text: String) -> TimeRecord? {
    if let dateTime = parse(text, as: .dateTime), let time = dateTime.time { return time }
    guard var scanner = ISOStringScanner(text) else { return nil }
    return scanner.annotatedTime()
  }
}

extension ISOStringScanner {
  /// AnnotatedTime: a time, optionally after "T", with an optional UTC
  /// offset and annotations. Without the "T", what precedes the
  /// annotations must not also read as a year and month or a month and
  /// day.
  mutating func annotatedTime() -> TimeRecord? {
    let hasDesignator = consume(anyOf: "Tt")
    guard let time = time() else { return nil }
    if peek() == UInt8(ascii: "+") || peek() == UInt8(ascii: "-") {
      guard utcOffset(subMinutePrecision: true) != nil else { return nil }
    }
    let timeEnd = position
    _ = timeZoneAnnotation()
    guard calendarAnnotation() != nil, isAtEnd else { return nil }
    if !hasDesignator {
      let prefix = String(decoding: bytes[..<timeEnd], as: UTF8.self)
      guard !Self.isYearMonth(prefix), !Self.isMonthDay(prefix) else { return nil }
    }
    return time
  }

  /// Whether `text` is a DateSpecYearMonth: four digits, perhaps a "-",
  /// and a month.
  private static func isYearMonth(_ text: String) -> Bool {
    guard var scanner = ISOStringScanner(text), scanner.digits(4) != nil else { return false }
    _ = scanner.consume("-")
    guard let month = scanner.digits(2) else { return false }
    return (1...12).contains(month) && scanner.isAtEnd
  }

  /// Whether `text` is a DateSpecMonthDay: a month, perhaps a "-", and a
  /// day that month has in some year.
  private static func isMonthDay(_ text: String) -> Bool {
    guard var scanner = ISOStringScanner(text), let month = scanner.digits(2) else {
      return false
    }
    _ = scanner.consume("-")
    guard let day = scanner.digits(2), scanner.isAtEnd else { return false }
    return ISODate(year: 1972, month: month, day: day).isValid
  }
}
