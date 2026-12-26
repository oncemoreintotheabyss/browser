import Intl

/// A Date Duration Record: years, months, weeks, and days, of one sign.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-date-duration-records>
struct DateDuration: Equatable {
  var years = 0
  var months = 0
  var weeks = 0
  var days = 0

  /// The duration as a Duration Record with no time.
  var record: DurationRecord {
    var record = DurationRecord()
    record.years = Double(years)
    record.months = Double(months)
    record.weeks = Double(weeks)
    record.days = Double(days)
    return record
  }
}

extension DurationRecord {
  /// ToInternalDurationRecord's date part: the years, months, weeks, and
  /// days as they are.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-tointernaldurationrecord>
  var calendarDuration: DateDuration {
    DateDuration(years: Int(years), months: Int(months), weeks: Int(weeks), days: Int(days))
  }

  /// ToDateDurationRecordWithoutTime: the date fields, with the days and
  /// time fields as whole 24-hour days, the rest dropped. Valid
  /// durations only.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-todatedurationrecordwithouttime>
  var dateDuration: DateDuration {
    let days = (dayAndTimeNanoseconds ?? 0) / TemporalUnit.day.nanoseconds
    return DateDuration(
      years: Int(years), months: Int(months), weeks: Int(weeks), days: Int(days))
  }
}

/// The ISO 8601 calendar's date arithmetic.
extension ISODate {
  /// CalendarDateAdd in the ISO 8601 calendar: years and months first,
  /// the day regulated to the month they reach, then weeks and days. Nil
  /// where it throws a RangeError: a day the month lacks under "reject",
  /// or a result outside the limits.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-calendardateadd>
  func adding(_ duration: DateDuration, isConstrained: Bool, calendar: String = "iso8601")
    -> ISODate?
  {
    if let system = CalendarSystem(calendar) {
      let calendarDuration = CalendarDuration(
        years: duration.years, months: duration.months, weeks: duration.weeks,
        days: duration.days)
      guard
        let epochDays = system.adding(
          calendarDuration, to: epochDays, overflow: isConstrained ? .constrain : .reject)
      else { return nil }
      let result = ISODate(epochDays: epochDays)
      return result.isWithinLimits ? result : nil
    }
    let yearMonth = ISODate(year: year + duration.years, balancingMonth: month + duration.months)
    guard
      let regulated = ISODate.regulated(
        year: yearMonth.year, month: yearMonth.month, day: day, isConstrained: isConstrained)
    else { return nil }
    let result = ISODate(epochDays: regulated.epochDays + duration.weeks * 7 + duration.days)
    return result.isWithinLimits ? result : nil
  }

  /// CalendarDateUntil in the ISO 8601 calendar: the years, months,
  /// weeks, and days from this date to `other`, none larger than
  /// `largestUnit`.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-calendardateuntil>
  func until(_ other: ISODate, largestUnit: TemporalUnit, calendar: String = "iso8601")
    -> DateDuration
  {
    if other == self { return DateDuration() }
    if let system = CalendarSystem(calendar) {
      let unit: CalendarDurationUnit =
        switch largestUnit {
        case .year: .year
        case .month: .month
        case .week: .week
        default: .day
        }
      let difference = system.difference(from: epochDays, to: other.epochDays, largestUnit: unit)
      return DateDuration(
        years: difference.years, months: difference.months, weeks: difference.weeks,
        days: difference.days)
    }
    let sign = other > self ? 1 : -1
    var years = 0
    var months = 0
    if largestUnit == .year || largestUnit == .month {
      var candidateYears = other.year - year
      if candidateYears != 0 { candidateYears -= sign }
      while !surpasses(other, sign: sign, years: candidateYears, months: 0) {
        years = candidateYears
        candidateYears += sign
      }
      var candidateMonths = sign
      while !surpasses(other, sign: sign, years: years, months: candidateMonths) {
        months = candidateMonths
        candidateMonths += sign
      }
      if largestUnit == .month {
        months += years * 12
        years = 0
      }
    }
    let yearMonth = ISODate(year: year + years, balancingMonth: month + months)
    let start = ISODate(
      year: yearMonth.year, month: yearMonth.month, day: min(day, yearMonth.daysInMonth))
    var days = other.epochDays - start.epochDays
    var weeks = 0
    if largestUnit == .week {
      weeks = days / 7
      days %= 7
    }
    return DateDuration(years: years, months: months, weeks: weeks, days: days)
  }

  /// ISODateSurpasses with no weeks or days: whether this date's day of
  /// the month, unregulated, `years` and `months` on, is past `target`
  /// in the direction of `sign`.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-isodatesurpasses>
  private func surpasses(_ target: ISODate, sign: Int, years: Int, months: Int) -> Bool {
    let moved = ISODate(year: year + years, balancingMonth: month + months)
    if moved.year != target.year { return sign * (moved.year - target.year) > 0 }
    if moved.month != target.month { return sign * (moved.month - target.month) > 0 }
    return sign * (day - target.day) > 0
  }
}
