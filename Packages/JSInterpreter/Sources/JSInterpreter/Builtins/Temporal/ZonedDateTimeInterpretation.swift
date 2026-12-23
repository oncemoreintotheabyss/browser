import JSHeap

/// What a UTC offset given with a wall-clock time means.
enum OffsetBehaviour: Equatable {
  /// An offset to weigh by the offset option, in nanoseconds.
  case option(Int128)
  /// "Z": the time is UTC.
  case exact
  /// No offset: the time is the zone's wall-clock time.
  case wall
}

/// How an offset that disagrees with the time zone is treated.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-gettemporaloffsetoption>
enum OffsetOption: String {
  case ignore
  case prefer
  case reject
  case use
}

/// How InterpretISODateTimeOffset turns a wall-clock time and an offset
/// into an exact time.
struct OffsetResolution {
  var behaviour: OffsetBehaviour
  var disambiguation = Disambiguation.compatible
  var offsetOption = OffsetOption.reject
  /// Whether an offset given to the minute matches the zone's rounded
  /// to the minute.
  var matchesMinutes = false
}

extension JSRuntime {
  /// GetTemporalDisambiguationOption.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-gettemporaldisambiguationoption>
  mutating func disambiguationOption(_ options: JSObject?) throws(JSThrow) -> Disambiguation {
    let value = try temporalStringOption(
      options, "disambiguation", allowed: ["compatible", "earlier", "later", "reject"])
    return value.flatMap(Disambiguation.init(rawValue:)) ?? .compatible
  }

  /// GetTemporalOffsetOption.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-gettemporaloffsetoption>
  mutating func offsetOption(_ options: JSObject?, fallback: OffsetOption) throws(JSThrow)
    -> OffsetOption
  {
    let value = try temporalStringOption(
      options, "offset", allowed: ["prefer", "use", "ignore", "reject"])
    return value.flatMap(OffsetOption.init(rawValue:)) ?? fallback
  }

  /// InterpretISODateTimeOffset: the exact time of a wall-clock date and
  /// time (nil for the start of the day) in a time zone, with the offset
  /// given used, ignored, preferred, or required, as `resolution` says.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-interpretisodatetimeoffset>
  mutating func interpretISODateTimeOffset(
    _ date: ISODate, _ time: TimeRecord?, in timeZone: TemporalTimeZone,
    _ resolution: OffsetResolution
  ) throws(JSThrow) -> Int128 {
    guard let time else {
      guard let start = timeZone.startOfDay(date) else { throw outOfRange() }
      return start
    }
    let dateTime = ISODateTime(date: date, time: time)
    var offset: Int128 = 0
    switch resolution.behaviour {
    case .wall:
      return try epochNanoseconds(timeZone, dateTime, resolution.disambiguation)
    case .exact:
      break
    case .option(let given):
      if resolution.offsetOption == .ignore {
        return try epochNanoseconds(timeZone, dateTime, resolution.disambiguation)
      }
      offset = given
    }
    if resolution.behaviour == .exact || resolution.offsetOption == .use {
      let exact = dateTime.adding(nanoseconds: -offset)
      guard abs(exact.date.epochDays) <= 100_000_000,
        EpochNanoseconds.isValid(exact.epochNanoseconds)
      else { throw outOfRange() }
      return exact.epochNanoseconds
    }
    return try epochNanoseconds(dateTime, in: timeZone, preferring: offset, resolution)
  }

  /// InterpretISODateTimeOffset's last steps, for the offset options
  /// "prefer" and "reject": the exact time at which the zone has the
  /// offset given, or with "prefer" the one disambiguation chooses.
  /// With `matchesMinutes`, an offset given to the minute matches the
  /// zone's rounded to the minute.
  private mutating func epochNanoseconds(
    _ dateTime: ISODateTime, in timeZone: TemporalTimeZone, preferring offset: Int128,
    _ resolution: OffsetResolution
  ) throws(JSThrow) -> Int128 {
    guard abs(dateTime.date.epochDays) <= 100_000_000,
      let possible = timeZone.possibleEpochNanoseconds(dateTime)
    else { throw outOfRange() }
    let local = dateTime.epochNanoseconds
    for candidate in possible {
      let candidateOffset = local - candidate
      if candidateOffset == offset { return candidate }
      let rounded = RoundingMode.halfExpand.round(
        candidateOffset, toIncrement: TemporalUnit.minute.nanoseconds)
      if resolution.matchesMinutes, rounded == offset { return candidate }
    }
    if resolution.offsetOption == .reject {
      throw makeError(.rangeError, "The offset does not agree with the time zone")
    }
    guard let result = timeZone.disambiguate(possible, dateTime, resolution.disambiguation)
    else { throw makeError(.rangeError, "The date-time is ambiguous or out of range") }
    return result
  }

  /// GetEpochNanosecondsFor, with its RangeError.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-getepochnanosecondsfor>
  mutating func epochNanoseconds(
    _ timeZone: TemporalTimeZone, _ dateTime: ISODateTime, _ disambiguation: Disambiguation
  ) throws(JSThrow) -> Int128 {
    guard let result = timeZone.epochNanoseconds(dateTime, disambiguation) else {
      throw makeError(.rangeError, "The date-time is ambiguous or out of range in the time zone")
    }
    return result
  }

  private mutating func outOfRange() -> JSThrow {
    makeError(.rangeError, "The date-time is out of range")
  }
}
