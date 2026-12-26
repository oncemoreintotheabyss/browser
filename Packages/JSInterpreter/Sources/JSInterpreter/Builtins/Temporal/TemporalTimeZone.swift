import Foundation
import Intl

/// A time zone as Temporal keeps one: a UTC offset in whole minutes, or
/// an available named time zone, whose rules come from Foundation.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-time-zones>
enum TemporalTimeZone: Equatable {
  case offset(minutes: Int)
  case named(String)

  /// The time zone a TimeZoneIdentifier names, or nil when it is
  /// malformed or no available named time zone.
  init?(identifier: String) {
    guard var scanner = ISOStringScanner(identifier),
      scanner.timeZoneIdentifier() != nil, scanner.isAtEnd
    else { return nil }
    if var offsetScanner = ISOStringScanner(identifier),
      let offset = offsetScanner.utcOffset(subMinutePrecision: false)
    {
      self = .offset(minutes: Int(offset.nanoseconds / TemporalUnit.minute.nanoseconds))
      return
    }
    guard let name = Self.availableName(identifier) else { return nil }
    self = .named(name)
  }

  /// The identifier: an offset as "+01:00", or the zone's name in the
  /// case the database gives it.
  var identifier: String {
    switch self {
    case .offset(let minutes): Self.formatOffset(Int128(minutes) * TemporalUnit.minute.nanoseconds)
    case .named(let name): name
    }
  }

  /// GetOffsetNanosecondsFor: the zone's UTC offset at an exact time.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-getoffsetnanosecondsfor>
  func offsetNanoseconds(at epochNanoseconds: Int128) -> Int128 {
    switch self {
    case .offset(let minutes):
      return Int128(minutes) * TemporalUnit.minute.nanoseconds
    case .named(let name):
      guard name != "UTC", let zone = TimeZone(identifier: name) else { return 0 }
      let seconds = Double(JSRuntime.floorDivide(epochNanoseconds, TemporalUnit.second.nanoseconds))
      return Int128(zone.secondsFromGMT(for: Date(timeIntervalSince1970: seconds)))
        * TemporalUnit.second.nanoseconds
    }
  }

  /// GetISODateTimeFor: the date and time of day in the zone at an exact
  /// time.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-getisodatetimefor>
  func dateTime(at epochNanoseconds: Int128) -> ISODateTime {
    let epoch = ISODateTime(date: ISODate(year: 1970, month: 1, day: 1))
    return epoch.adding(nanoseconds: epochNanoseconds + offsetNanoseconds(at: epochNanoseconds))
  }

  /// FormatUTCOffsetNanoseconds to the minute, as "+01:00": the offset
  /// rounded half away from zero to whole minutes
  /// (FormatDateTimeUTCOffsetRounded).
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-formatdatetimeutcoffsetrounded>
  static func formatOffset(_ nanoseconds: Int128) -> String {
    let rounded = RoundingMode.halfExpand.round(
      nanoseconds, toIncrement: TemporalUnit.minute.nanoseconds)
    let minutes = Int(abs(rounded) / TemporalUnit.minute.nanoseconds)
    let sign = rounded < 0 ? "-" : "+"
    return sign + JSRuntime.pad(Double(minutes / 60)) + ":" + JSRuntime.pad(Double(minutes % 60))
  }

  /// GetAvailableNamedTimeZoneIdentifier: the name as IANA spells it,
  /// matched without regard to case, or nil for a name that is not IANA's.
  private static func availableName(_ name: String) -> String? {
    TimeZoneIdentifiers.available(name)?.identifier
  }

  /// TimeZoneEquals: offset zones by their offsets, and named zones by
  /// their primary identifiers, so a Link equals its zone.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-timezoneequals>
  static func == (one: TemporalTimeZone, two: TemporalTimeZone) -> Bool {
    switch (one, two) {
    case (.offset(let first), .offset(let second)): first == second
    case (.named(let first), .named(let second)):
      first == second || primaryIdentifier(first) == primaryIdentifier(second)
    default: false
    }
  }

  private static func primaryIdentifier(_ name: String) -> String {
    TimeZoneIdentifiers.available(name)?.primaryIdentifier ?? name
  }
}
