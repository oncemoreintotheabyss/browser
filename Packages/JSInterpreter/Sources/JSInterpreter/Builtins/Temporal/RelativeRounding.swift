/// An Internal Duration Record: a date duration and a time duration in
/// nanoseconds.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-internal-duration-records>
struct InternalDuration: Equatable {
  var date = DateDuration()
  var time: Int128 = 0
}

/// RoundRelativeDuration: rounding a duration measured from a date and
/// time of day to a destination, by the calendar, and in a time zone when
/// there is one.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-roundrelativeduration>
struct RelativeRounding {
  /// The date the duration is measured from.
  var origin: ISODate
  /// The time of day it is measured from, in nanoseconds since midnight.
  var originTime: Int128 = 0
  /// The epoch nanoseconds of the date and time the duration reaches.
  var destination: Int128
  var settings: DifferenceSettings
  /// The time zone the dates are in, or nil for UTC with 24-hour days.
  var timeZone: TemporalTimeZone?
  /// The calendar the date units are reckoned in.
  var calendar = "iso8601"
  /// The exact time the duration is measured from, where a time zone may
  /// show the origin's date and time twice; nil to resolve them.
  var originEpochNanoseconds: Int128?

  /// Whether `unit` varies in length: a calendar unit, or a day in a
  /// time zone.
  func isIrregular(_ unit: TemporalUnit) -> Bool {
    unit <= .week || (timeZone != nil && unit == .day)
  }

  /// The rounded duration, or nil where the specification throws a
  /// RangeError: a date outside the limits.
  func round(_ duration: InternalDuration) -> InternalDuration? {
    let sign = Self.sign(of: duration)
    let nudge: DurationNudge? =
      if isIrregular(settings.smallestUnit) {
        nudgeToCalendarUnit(duration, sign: sign)
      } else if timeZone != nil {
        nudgeToZonedTime(duration, sign: sign)
      } else {
        nudgeToDayOrTime(duration)
      }
    guard let nudge else { return nil }
    guard nudge.didExpand, settings.smallestUnit != .week else { return nudge.duration }
    return bubble(
      nudge.duration, sign: sign, nudged: nudge.epochNanoseconds,
      from: min(settings.smallestUnit, .day))
  }

  /// TotalRelativeDuration without a time zone: the duration as a
  /// fractional number of the smallest unit, or nil where the
  /// specification throws a RangeError.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-totalrelativeduration>
  func total(_ duration: InternalDuration) -> Double? {
    let unit = settings.smallestUnit
    guard isIrregular(unit) else {
      let time = duration.time + Int128(duration.date.days) * TemporalUnit.day.nanoseconds
      return JSRuntime.quotient(time, unit.nanoseconds)
    }
    let sign = Self.sign(of: duration)
    guard let window = windowAroundDestination(duration.date, sign: sign) else { return nil }
    // NudgeToCalendarUnit's total, r1 + (destination - start) / (end -
    // start) × sign, as one exact fraction.
    let length = window.endNanoseconds - window.startNanoseconds
    let progress = destination - window.startNanoseconds
    let numerator = Int128(window.unitsAtStart(unit)) * length + progress * Int128(sign)
    return JSRuntime.quotient(numerator * length.signum(), max(abs(length), 1))
  }

  /// The epoch nanoseconds of a date at the origin's time of day, in the
  /// time zone or UTC; nil where the time zone throws a RangeError.
  func epochNanoseconds(_ date: ISODate) -> Int128? {
    let dateTime = ISODateTime(date: date, time: TimeRecord(wrapping: originTime))
    guard let timeZone else { return dateTime.epochNanoseconds }
    return timeZone.epochNanoseconds(dateTime, .compatible)
  }

  /// The date `duration` reaches from the origin, constrained.
  private func end(_ duration: DateDuration) -> Int128? {
    origin.adding(duration, isConstrained: true, calendar: calendar).flatMap(epochNanoseconds)
  }

  /// NudgeToCalendarUnit: the duration rounded to a whole number of the
  /// smallest unit, a year, month, or week, between the two whole numbers
  /// the destination falls between.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-nudgetocalendarunit>
  private func nudgeToCalendarUnit(_ duration: InternalDuration, sign: Int) -> DurationNudge? {
    guard let window = windowAroundDestination(duration.date, sign: sign) else { return nil }
    let start = window.startNanoseconds
    let end = window.endNanoseconds
    let progress = (destination - start).magnitude
    let length = (end - start).magnitude
    let increment = Int(settings.increment)
    let lower = abs(window.unitsAtStart(settings.smallestUnit))
    var expands = progress == length
    if !expands, progress != 0 {
      let twice = progress * 2
      let comparison: Int128 = twice == length ? 0 : twice > length ? 1 : -1
      expands = settings.mode.unsigned(isNegative: sign < 0)
        .roundsUp(lower: Int128(lower / increment), comparison: comparison)
    }
    let result = expands ? window.end : window.start
    return DurationNudge(
      duration: InternalDuration(date: result), epochNanoseconds: expands ? end : start,
      didExpand: expands || window.isShifted)
  }

  /// The nudge window NudgeToCalendarUnit settles on: the first, or when
  /// the destination lies past its end, the one an increment further.
  private func windowAroundDestination(_ duration: DateDuration, sign: Int) -> NudgeWindow? {
    guard let window = nudgeWindow(duration, sign: sign, isShifted: false) else { return nil }
    let start = window.startNanoseconds
    let end = window.endNanoseconds
    if (min(start, end)...max(start, end)).contains(destination) { return window }
    return nudgeWindow(duration, sign: sign, isShifted: true)
  }

  /// ComputeNudgeWindow without a time zone: the durations at the whole
  /// numbers of the smallest unit on either side of `duration`, start
  /// truncated to the increment, and shifted one increment on when
  /// `isShifted`, with the epoch nanoseconds they reach.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-computenudgewindow>
  private func nudgeWindow(_ duration: DateDuration, sign: Int, isShifted: Bool) -> NudgeWindow? {
    let increment = Int(settings.increment)
    let shift = isShifted ? increment * sign : 0
    func truncated(_ value: Int) -> Int { value / increment * increment + shift }
    var start = duration
    var end = duration
    switch settings.smallestUnit {
    case .year:
      start = DateDuration(years: truncated(duration.years))
      end = DateDuration(years: start.years + increment * sign)
    case .month:
      start = DateDuration(years: duration.years, months: truncated(duration.months))
      end = DateDuration(years: duration.years, months: start.months + increment * sign)
    case .week:
      let yearsMonths = DateDuration(years: duration.years, months: duration.months)
      guard let weeksStart = origin.adding(yearsMonths, isConstrained: true, calendar: calendar)
      else { return nil }
      let weeksEnd = ISODate(epochDays: weeksStart.epochDays + duration.days)
      let weeks = truncated(
        duration.weeks + weeksStart.until(weeksEnd, largestUnit: .week, calendar: calendar).weeks)
      start = DateDuration(years: duration.years, months: duration.months, weeks: weeks)
      end = DateDuration(
        years: duration.years, months: duration.months, weeks: weeks + increment * sign)
    default:
      start.days = truncated(duration.days)
      end.days = start.days + increment * sign
    }
    // A window that starts at the origin starts at its exact time, which
    // in a time zone's repeated hour is not always the earlier one.
    let startsAtOrigin = start == DateDuration() ? originEpochNanoseconds : nil
    guard let startNanoseconds = startsAtOrigin ?? self.end(start),
      let endNanoseconds = self.end(end)
    else {
      return nil
    }
    return NudgeWindow(
      start: start, end: end, startNanoseconds: startNanoseconds, endNanoseconds: endNanoseconds,
      isShifted: isShifted)
  }

  /// NudgeToDayOrTime: the days and time as one time duration rounded to
  /// the increment of the smallest unit, a day or shorter.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-nudgetodayortime>
  private func nudgeToDayOrTime(_ duration: InternalDuration) -> DurationNudge? {
    let day = TemporalUnit.day.nanoseconds
    let time = duration.time + Int128(duration.date.days) * day
    let increment = settings.increment * settings.smallestUnit.nanoseconds
    let rounded = settings.mode.round(time, toIncrement: increment)
    let dayDelta = rounded / day - time / day
    var result = InternalDuration(date: duration.date, time: rounded)
    result.date.days = 0
    if settings.largestUnit.isDateUnit {
      result.date.days = Int(rounded / day)
      result.time = rounded % day
    }
    return DurationNudge(
      duration: result, epochNanoseconds: destination + rounded - time,
      didExpand: dayDelta.signum() == time.signum())
  }

  /// BubbleRelativeDuration: after rounding up into a larger unit, each
  /// larger unit up to the largest that the nudged time reaches, carried.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-bubblerelativeduration>
  private func bubble(
    _ duration: InternalDuration, sign: Int, nudged: Int128, from startUnit: TemporalUnit
  ) -> InternalDuration? {
    var result = duration
    let largest = settings.largestUnit
    guard startUnit > largest else { return result }
    for unit in TemporalUnit.allCases.reversed() where unit < startUnit && unit >= largest {
      if unit == .week, largest != .week { continue }
      var candidate = DateDuration(years: result.date.years)
      switch unit {
      case .year: candidate.years += sign
      case .month: candidate.months = result.date.months + sign
      default:
        candidate.months = result.date.months
        candidate.weeks = result.date.weeks + sign
      }
      guard let end = end(candidate) else { return nil }
      if (nudged - end).signum() == Int128(-sign) { break }
      result = InternalDuration(date: candidate)
    }
    return result
  }

  /// InternalDurationSign, as 1 for zero.
  private static func sign(of duration: InternalDuration) -> Int {
    let date = duration.date
    for value in [date.years, date.months, date.weeks, date.days] where value != 0 {
      return value < 0 ? -1 : 1
    }
    return duration.time < 0 ? -1 : 1
  }
}

/// A Duration Nudge Result Record.
struct DurationNudge {
  var duration: InternalDuration
  var epochNanoseconds: Int128
  var didExpand: Bool
}

/// The durations ComputeNudgeWindow gives on either side.
struct NudgeWindow {
  var start: DateDuration
  var end: DateDuration
  var startNanoseconds: Int128
  var endNanoseconds: Int128
  /// Whether the window was moved one increment on to reach the
  /// destination.
  var isShifted: Bool

  /// The number of `unit` at the start.
  func unitsAtStart(_ unit: TemporalUnit) -> Int {
    switch unit {
    case .year: start.years
    case .month: start.months
    case .week: start.weeks
    default: start.days
    }
  }
}
