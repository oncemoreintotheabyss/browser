import Intl
import JSHeap

/// CalendarDateFromFields, CalendarYearMonthFromFields, and
/// CalendarMonthDayFromFields in any calendar: the ISO 8601 calendar's
/// own, or the Intl package's for the others.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-calendardatefromfields>
extension JSRuntime {
  /// What a property bag describes, for CalendarResolveFields.
  enum FieldsType {
    case date
    case yearMonth
    case monthDay
  }

  /// CalendarDateFromFields.
  mutating func calendarDate(from fields: CalendarFields, calendar: String, isConstrained: Bool)
    throws(JSThrow) -> ISODate
  {
    guard let system = CalendarSystem(calendar) else {
      return try isoDate(from: fields, isConstrained: isConstrained)
    }
    let resolved = try resolveFields(fields, system, .date)
    let overflow: CalendarOverflow = isConstrained ? .constrain : .reject
    guard
      let epochDays = system.epochDays(
        year: Self.clampedInteger(resolved.year ?? 0),
        month: Self.clampedInteger(resolved.month ?? 1), monthCode: resolved.parsedMonthCode,
        day: Self.clampedInteger(resolved.day ?? 1), overflow: overflow)
    else { throw makeError(.rangeError, "The date is not one of the calendar") }
    let date = ISODate(epochDays: epochDays)
    guard date.isWithinLimits else { throw makeError(.rangeError, "The date is out of range") }
    return date
  }

  /// CalendarYearMonthFromFields: the first day of the month.
  mutating func calendarYearMonth(
    from fields: CalendarFields, calendar: String, isConstrained: Bool
  ) throws(JSThrow) -> ISODate {
    guard let system = CalendarSystem(calendar) else {
      return try isoYearMonth(from: fields, isConstrained: isConstrained)
    }
    var resolved = try resolveFields(fields, system, .yearMonth)
    resolved.day = 1
    let overflow: CalendarOverflow = isConstrained ? .constrain : .reject
    guard
      let epochDays = system.epochDays(
        year: Self.clampedInteger(resolved.year ?? 0),
        month: Self.clampedInteger(resolved.month ?? 1), monthCode: resolved.parsedMonthCode,
        day: 1, overflow: overflow)
    else { throw makeError(.rangeError, "The month is not one of the calendar") }
    let date = ISODate(epochDays: epochDays)
    guard date.isYearMonthWithinLimits else {
      throw makeError(.rangeError, "The year and month are out of range")
    }
    return date
  }

  /// CalendarMonthDayFromFields: the reference day of the month and day.
  mutating func calendarMonthDay(
    from fields: CalendarFields, calendar: String, isConstrained: Bool
  ) throws(JSThrow) -> ISODate {
    guard let system = CalendarSystem(calendar) else {
      return try isoMonthDay(from: fields, isConstrained: isConstrained)
    }
    let resolved = try resolveFields(fields, system, .monthDay)
    let overflow: CalendarOverflow = isConstrained ? .constrain : .reject
    let day = Self.clampedInteger(resolved.day ?? 1)
    let epochDays: Int?
    if let year = resolved.year {
      epochDays = system.referenceEpochDays(
        year: Self.clampedInteger(year), month: Self.clampedInteger(resolved.month ?? 1),
        monthCode: resolved.parsedMonthCode, day: day, overflow: overflow)
    } else if let code = resolved.parsedMonthCode {
      epochDays = system.referenceEpochDays(monthCode: code, day: day, overflow: overflow)
    } else {
      epochDays = nil
    }
    guard let epochDays else {
      throw makeError(.rangeError, "The month and day are not ones of the calendar")
    }
    let date = ISODate(epochDays: epochDays)
    guard date.isWithinLimits else { throw makeError(.rangeError, "The date is out of range") }
    return date
  }
}

extension CalendarFields {
  /// The month code as the Intl package's, nil when unset; ToMonthCode
  /// has checked its form.
  var parsedMonthCode: MonthCode? {
    guard let monthCode else { return nil }
    let bytes = Array(monthCode.utf8)
    let number = Int(bytes[1] - 0x30) * 10 + Int(bytes[2] - 0x30)
    return MonthCode(number: number, isLeap: bytes.count == 4)
  }
}
