import Foundation

/// The string forms of a time value (ECMA-262 sections 21.4.4.35 to
/// 21.4.4.43): `toString`'s, `toUTCString`'s, and `toISOString`'s.
extension JSRuntime {
  static let weekDayNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
  static let monthNames = [
    "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
  ]

  /// ToDateString ( tv ): `Tue Feb 01 2022 00:00:00 GMT-0500 (Eastern
  /// Standard Time)`.
  ///
  /// ECMA-262 section 21.4.4.41.4: <https://tc39.es/ecma262/#sec-todatestring>
  func dateString(_ time: Double) -> String {
    guard !time.isNaN else { return "Invalid Date" }
    let local = localTime(time)
    return "\(Self.datePart(local)) \(Self.timePart(local))\(timeZonePart(time))"
  }

  /// DateString ( tv ): `Tue Feb 01 2022`.
  ///
  /// ECMA-262 section 21.4.4.41.2: <https://tc39.es/ecma262/#sec-datestring>
  static func datePart(_ time: Double) -> String {
    let weekDay = weekDayNames[Int(TimeValue.weekDay(time))]
    let month = monthNames[Int(TimeValue.monthFromTime(time))]
    let day = padded(TimeValue.dateFromTime(time), 2)
    return "\(weekDay) \(month) \(day) \(yearPart(TimeValue.yearFromTime(time)))"
  }

  /// TimeString ( tv ): `00:00:00 GMT`.
  ///
  /// ECMA-262 section 21.4.4.41.1: <https://tc39.es/ecma262/#sec-timestring>
  static func timePart(_ time: Double) -> String {
    let hour = padded(TimeValue.hourFromTime(time), 2)
    let minute = padded(TimeValue.minuteFromTime(time), 2)
    let second = padded(TimeValue.secondFromTime(time), 2)
    return "\(hour):\(minute):\(second) GMT"
  }

  /// TimeZoneString ( tv ): `-0500 (Eastern Standard Time)`, the name in
  /// English from Foundation.
  ///
  /// ECMA-262 section 21.4.4.41.3: <https://tc39.es/ecma262/#sec-timezoneestring>
  func timeZonePart(_ time: Double) -> String {
    let offset = offset(atUTC: time)
    let minutes = (abs(offset) / TimeValue.msPerMinute).rounded(.down)
    let hour = Self.padded((minutes / 60).rounded(.down), 2)
    let minute = Self.padded(TimeValue.modulo(minutes, 60), 2)
    let sign = offset >= 0 ? "+" : "-"
    let date = Date(timeIntervalSince1970: time / TimeValue.msPerSecond)
    let style: TimeZone.NameStyle =
      timeZone.isDaylightSavingTime(for: date) ? .daylightSaving : .standard
    let name = timeZone.localizedName(for: style, locale: Locale(identifier: "en_US"))
    return "\(sign)\(hour)\(minute)" + (name.map { " (\($0))" } ?? "")
  }

  /// A year in DateString: at least four digits, with `-` when negative.
  static func yearPart(_ year: Double) -> String {
    (year < 0 ? "-" : "") + padded(abs(year), 4)
  }

  /// Date.prototype.toUTCString's form: `Tue, 01 Feb 2022 05:00:00 GMT`.
  ///
  /// ECMA-262 section 21.4.4.43: <https://tc39.es/ecma262/#sec-date.prototype.toutcstring>
  static func utcString(_ time: Double) -> String {
    guard !time.isNaN else { return "Invalid Date" }
    let weekDay = weekDayNames[Int(TimeValue.weekDay(time))]
    let month = monthNames[Int(TimeValue.monthFromTime(time))]
    let day = padded(TimeValue.dateFromTime(time), 2)
    let year = yearPart(TimeValue.yearFromTime(time))
    return "\(weekDay), \(day) \(month) \(year) \(timePart(time))"
  }

  /// The Date Time String Format in UTC: `2022-02-01T05:00:00.000Z`, the
  /// year as six digits and a sign outside 0 to 9999.
  ///
  /// ECMA-262 section 21.4.1.32: <https://tc39.es/ecma262/#sec-date-time-string-format>
  static func isoString(_ time: Double) -> String {
    let year = TimeValue.yearFromTime(time)
    let yearText =
      (0...9999).contains(year) ? padded(year, 4) : (year < 0 ? "-" : "+") + padded(abs(year), 6)
    let month = padded(TimeValue.monthFromTime(time) + 1, 2)
    let day = padded(TimeValue.dateFromTime(time), 2)
    let hour = padded(TimeValue.hourFromTime(time), 2)
    let minute = padded(TimeValue.minuteFromTime(time), 2)
    let second = padded(TimeValue.secondFromTime(time), 2)
    let millisecond = padded(TimeValue.millisecondFromTime(time), 3)
    return "\(yearText)-\(month)-\(day)T\(hour):\(minute):\(second).\(millisecond)Z"
  }

  /// ToZeroPaddedDecimalString ( n, minLength ), for a whole number.
  static func padded(_ value: Double, _ width: Int) -> String {
    let digits = String(Int(value))
    return String(repeating: "0", count: max(0, width - digits.count)) + digits
  }
}
