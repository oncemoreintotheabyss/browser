extension ISODateTimeParse {
  /// ParseTemporalTimeString: the time of a TemporalTimeString, a date
  /// and time or a time alone, or nil where the specification throws a
  /// RangeError. Neither form may have "Z".
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-parsetemporaltimestring>
  static func time(_ text: String) -> TimeRecord? {
    if let dateTime = parse(text, as: .dateTime), let time = dateTime.time { return time }
    return annotatedTime(text)?.time
  }

  /// ParseISODateTime for a TemporalTimeString without a date: the time,
  /// its offset, and its annotations, on 1970-01-01. Nil where the
  /// specification throws a RangeError.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-parseisodatetime>
  static func annotatedTime(_ text: String) -> ISODateTimeParse? {
    guard var scanner = ISOStringScanner(text) else { return nil }
    return scanner.annotatedTime()
  }
}

extension ISOStringScanner {
  /// AnnotatedTime: a time, optionally after "T", with an optional UTC
  /// offset and annotations. Without the "T", what precedes the
  /// annotations must not also read as a year and month or a month and
  /// day.
  mutating func annotatedTime() -> ISODateTimeParse? {
    let hasDesignator = consume(anyOf: "Tt")
    guard let time = time() else { return nil }
    var result = ISODateTimeParse(date: ISODate(year: 1970, month: 1, day: 1), time: time)
    if peek() == UInt8(ascii: "+") || peek() == UInt8(ascii: "-") {
      guard let offset = utcOffset(subMinutePrecision: true) else { return nil }
      result.offset = offset
    }
    let timeEnd = position
    result.timeZone = timeZoneAnnotation()
    guard let calendar = calendarAnnotation(), isAtEnd else { return nil }
    result.calendar = calendar
    if !hasDesignator {
      let prefix = String(decoding: bytes[..<timeEnd], as: UTF8.self)
      guard !Self.isYearMonth(prefix), !Self.isMonthDay(prefix) else { return nil }
    }
    return result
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
