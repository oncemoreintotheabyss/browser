import JSHeap

extension CalendarFields {
  /// ISODateToFields for a year and month: the year and month code.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-isodatetofields>
  init(yearMonthOf date: ISODate, calendar: String = "iso8601") {
    let calendarDate = date.calendarDate(calendar)
    year = Double(calendarDate.year)
    monthCode = calendarDate.monthCode
  }

  /// ISODateToFields for a month and day: the month code and day.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-isodatetofields>
  init(monthDayOf date: ISODate, calendar: String = "iso8601") {
    let calendarDate = date.calendarDate(calendar)
    monthCode = calendarDate.monthCode
    day = Double(calendarDate.day)
  }
}

extension ISODate {
  /// ISOYearMonthWithinLimits: the month is within the months of the
  /// range of instants, April -271821 to September +275760.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-isoyearmonthwithinlimits>
  var isYearMonthWithinLimits: Bool {
    guard (-271_821...275_760).contains(year) else { return false }
    if year == -271_821 { return month >= 4 }
    if year == 275_760 { return month <= 9 }
    return true
  }
}

extension JSRuntime {
  /// CalendarYearMonthFromFields in the ISO 8601 calendar: the year and
  /// month resolved and regulated, with the first day of the month.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-calendaryearmonthfromfields>
  mutating func isoYearMonth(from fields: CalendarFields, isConstrained: Bool) throws(JSThrow)
    -> ISODate
  {
    guard let year = fields.year else { throw makeError(.typeError, "year is required") }
    let month = try resolvedMonth(fields)
    guard
      let date = ISODate.regulated(
        year: Self.clampedInteger(year), month: Self.clampedInteger(month), day: 1,
        isConstrained: isConstrained),
      date.isYearMonthWithinLimits
    else { throw makeError(.rangeError, "The year and month are out of range") }
    return date
  }

  /// CalendarMonthDayFromFields in the ISO 8601 calendar: the month and
  /// day resolved and regulated in the year given, or 1972, a leap year,
  /// and kept with 1972 as the reference year.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-calendarmonthdayfromfields>
  mutating func isoMonthDay(from fields: CalendarFields, isConstrained: Bool) throws(JSThrow)
    -> ISODate
  {
    guard let day = fields.day else { throw makeError(.typeError, "day is required") }
    let month = try resolvedMonth(fields)
    // The year only decides whether February has a 29th; its remainder
    // by 400 decides that the same way, and fits an Int.
    let year = Int((fields.year ?? 1972).truncatingRemainder(dividingBy: 400))
    guard
      let date = ISODate.regulated(
        year: year, month: Self.clampedInteger(month),
        day: Self.clampedInteger(day), isConstrained: isConstrained)
    else { throw makeError(.rangeError, "The month and day are invalid") }
    return ISODate(year: 1972, month: date.month, day: date.day)
  }
}
