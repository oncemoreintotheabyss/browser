extension RelativeRounding {
  /// NudgeToZonedTime: the time rounded within the day the date part
  /// reaches, as long as that day is in the time zone, or rounded again
  /// past its end into the next.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-nudgetozonedtime>
  func nudgeToZonedTime(_ duration: InternalDuration, sign: Int) -> DurationNudge? {
    guard let start = origin.adding(duration.date, isConstrained: true, calendar: calendar)
    else { return nil }
    let end = ISODate(epochDays: start.epochDays + sign)
    guard let startNanoseconds = epochNanoseconds(start),
      let endNanoseconds = epochNanoseconds(end)
    else { return nil }
    let daySpan = endNanoseconds - startNanoseconds
    let increment = settings.increment * settings.smallestUnit.nanoseconds
    var rounded = settings.mode.round(duration.time, toIncrement: increment)
    let beyondDaySpan = rounded - daySpan
    let didRoundBeyondDay = beyondDaySpan.signum() != Int128(-sign)
    var dayDelta = 0
    var nudged = startNanoseconds + rounded
    if didRoundBeyondDay {
      dayDelta = sign
      rounded = settings.mode.round(beyondDaySpan, toIncrement: increment)
      nudged = endNanoseconds + rounded
    }
    var date = duration.date
    date.days += dayDelta
    return DurationNudge(
      duration: InternalDuration(date: date, time: rounded), epochNanoseconds: nudged,
      didExpand: didRoundBeyondDay)
  }
}
