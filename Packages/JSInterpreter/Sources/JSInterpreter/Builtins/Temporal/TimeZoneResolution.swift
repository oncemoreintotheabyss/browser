/// How a wall-clock time a time zone skips or repeats resolves to an
/// exact time.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-gettemporaldisambiguationoption>
enum Disambiguation: String {
  case compatible
  case earlier
  case later
  case reject
}

/// Exact times from a time zone's wall-clock times. Nil results are
/// where the specification throws a RangeError.
extension TemporalTimeZone {
  /// GetPossibleEpochNanoseconds: the exact times at which the zone's
  /// clocks show `dateTime`: none in a gap, two in an overlap. Nil when a
  /// time is out of range.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-getpossibleepochnanoseconds>
  func possibleEpochNanoseconds(_ dateTime: ISODateTime) -> [Int128]? {
    let local = dateTime.epochNanoseconds
    let candidates: [Int128]
    switch self {
    case .offset(let minutes):
      candidates = [local - Int128(minutes) * TemporalUnit.minute.nanoseconds]
    case .named:
      // CheckISODaysRange.
      guard abs(dateTime.date.epochDays) <= 100_000_000 else { return nil }
      // A zone's offset changes far less than daily, so the offsets a
      // day either side are every offset the wall-clock time can have.
      let day = TemporalUnit.day.nanoseconds
      let offsets = Set([local - day, local, local + day].map { offsetNanoseconds(at: $0) })
      candidates = offsets.map { local - $0 }.filter { offsetNanoseconds(at: $0) == local - $0 }
        .sorted()
    }
    guard candidates.allSatisfy(EpochNanoseconds.isValid) else { return nil }
    return candidates
  }

  /// GetEpochNanosecondsFor: the exact time of `dateTime`, a skipped or
  /// repeated one resolved by `disambiguation`.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-getepochnanosecondsfor>
  func epochNanoseconds(_ dateTime: ISODateTime, _ disambiguation: Disambiguation) -> Int128? {
    guard let possible = possibleEpochNanoseconds(dateTime) else { return nil }
    return disambiguate(possible, dateTime, disambiguation)
  }

  /// DisambiguatePossibleEpochNanoseconds: the one exact time, or the
  /// earlier or later of two; in a gap, the wall-clock time moved back or
  /// forward by the gap's length.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-disambiguatepossibleepochnanoseconds>
  func disambiguate(
    _ possible: [Int128], _ dateTime: ISODateTime, _ disambiguation: Disambiguation
  ) -> Int128? {
    if possible.count == 1 { return possible[0] }
    if !possible.isEmpty {
      switch disambiguation {
      case .compatible, .earlier: return possible.first
      case .later: return possible.last
      case .reject: return nil
      }
    }
    guard disambiguation != .reject else { return nil }
    let day = TemporalUnit.day.nanoseconds
    let before = dateTime.epochNanoseconds - day
    let after = dateTime.epochNanoseconds + day
    guard EpochNanoseconds.isValid(before), EpochNanoseconds.isValid(after) else { return nil }
    let gap = offsetNanoseconds(at: after) - offsetNanoseconds(at: before)
    if disambiguation == .earlier {
      return possibleEpochNanoseconds(dateTime.adding(nanoseconds: -gap))?.first
    }
    return possibleEpochNanoseconds(dateTime.adding(nanoseconds: gap))?.last
  }

  /// GetStartOfDay: the first exact time of `date` in the zone, midnight
  /// or, when the zone skips midnight, the transition that skips it.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-getstartofday>
  func startOfDay(_ date: ISODate) -> Int128? {
    let midnight = ISODateTime(date: date)
    guard let possible = possibleEpochNanoseconds(midnight) else { return nil }
    if let first = possible.first { return first }
    return transition(after: midnight.epochNanoseconds - TemporalUnit.day.nanoseconds)
  }

  /// The first exact time within two days after `start` at which the
  /// zone's offset changes, found by bisection to the second, or nil.
  func transition(after start: Int128) -> Int128? {
    let second = TemporalUnit.second.nanoseconds
    var low = JSRuntime.floorDivide(start, second) * second
    var high = low + 2 * TemporalUnit.day.nanoseconds
    let offset = offsetNanoseconds(at: low)
    guard offsetNanoseconds(at: high) != offset else { return nil }
    while high - low > second {
      let middle = low + (high - low) / second / 2 * second
      if offsetNanoseconds(at: middle) == offset { low = middle } else { high = middle }
    }
    return high > start ? high : nil
  }
}
