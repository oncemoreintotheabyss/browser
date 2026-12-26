extension ISODateTimeParse {
  /// ParseISODateTime for a TemporalYearMonthString: a date and time,
  /// or a year and month alone, whose day is then 1.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-parseisodatetime>
  static func yearMonth(_ text: String) -> ISODateTimeParse? {
    if let dateTime = parse(text, as: .dateTime) { return dateTime }
    guard var scanner = ISOStringScanner(text) else { return nil }
    return scanner.annotatedYearMonth()
  }

  /// ParseISODateTime for a TemporalMonthDayString: a date and time, or
  /// a month and day alone, whose year is then 1972.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-parseisodatetime>
  static func monthDay(_ text: String) -> ISODateTimeParse? {
    if let dateTime = parse(text, as: .dateTime) { return dateTime }
    guard var scanner = ISOStringScanner(text) else { return nil }
    return scanner.annotatedMonthDay()
  }
}

extension ISOStringScanner {
  /// AnnotatedYearMonth: DateSpecYearMonth, then annotations.
  mutating func annotatedYearMonth() -> ISODateTimeParse? {
    guard let year = year() else { return nil }
    _ = consume("-")
    guard let month = digits(2), (1...12).contains(month) else { return nil }
    return annotated(ISODate(year: year, month: month, day: 1))
  }

  /// AnnotatedMonthDay: DateSpecMonthDay, perhaps after "--", then
  /// annotations. The day must be one the month has in a leap year.
  mutating func annotatedMonthDay() -> ISODateTimeParse? {
    if consume("-"), !consume("-") { return nil }
    guard let month = digits(2) else { return nil }
    _ = consume("-")
    guard let day = digits(2) else { return nil }
    let date = ISODate(year: 1972, month: month, day: day)
    guard date.isValid else { return nil }
    return annotated(date)
  }

  /// The record of `date` with the time zone annotation and annotations
  /// that end the string, or nil; nil too for a calendar other than ISO
  /// 8601's, which needs a full date.
  private mutating func annotated(_ date: ISODate) -> ISODateTimeParse? {
    var result = ISODateTimeParse(date: date)
    result.timeZone = timeZoneAnnotation()
    guard let calendar = calendarAnnotation(), isAtEnd else { return nil }
    if let calendar, calendar.lowercased() != "iso8601" { return nil }
    result.calendar = calendar
    return result
  }
}
