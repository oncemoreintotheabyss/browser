/// A duration's time fields as one exact time duration, and back.
extension DurationRecord {
  /// TimeDurationFromComponents: the hours and smaller fields together,
  /// in nanoseconds; days are not included.
  ///
  /// Temporal section 7.5.6: <https://tc39.es/proposal-temporal/#sec-temporal-timedurationfromcomponents>
  var timeNanoseconds: Int128 {
    Int128(hours) * TemporalUnit.hour.nanoseconds + Int128(minutes)
      * TemporalUnit.minute.nanoseconds + subMinuteNanoseconds
  }

  /// TemporalDurationFromInternal: the date fields kept and `time` spread
  /// over the time fields, from `largestUnit` down; a date unit spreads
  /// it from days, added to the days there are.
  ///
  /// Temporal section 7.5.31: <https://tc39.es/proposal-temporal/#sec-temporal-temporaldurationfrominternal>
  func withTime(_ time: Int128, balancedFrom largestUnit: TemporalUnit) -> DurationRecord {
    var result = DurationRecord()
    result.years = years
    result.months = months
    result.weeks = weeks
    result.days = days
    let top = largestUnit.isDateUnit ? TemporalUnit.day : largestUnit
    let sign: Double = time < 0 ? -1 : 1
    var remainder = time.magnitude
    for unit in TemporalUnit.allCases where unit >= top {
      let amount = remainder / unit.nanoseconds.magnitude
      remainder %= unit.nanoseconds.magnitude
      if amount != 0 { result.values[unit.rawValue] += sign * Double(amount) }
    }
    return result
  }
}
