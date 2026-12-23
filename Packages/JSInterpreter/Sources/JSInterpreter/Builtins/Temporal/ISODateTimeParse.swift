/// An ISO Date-Time Parse Record: what ParseISODateTime reads from a
/// Temporal string.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-parseisodatetime>
struct ISODateTimeParse: Equatable {
  /// The goal symbols of the grammar a string is read by.
  enum Goal {
    /// TemporalDateTimeString[~Zoned]: a date, optionally a time and a
    /// numeric UTC offset, never "Z".
    case dateTime
    /// TemporalInstantString: a date, a time, and "Z" or a UTC offset.
    case instant
    /// TemporalDateTimeString[+Zoned]: a date, optionally a time and "Z"
    /// or a UTC offset, and a time zone annotation.
    case zonedDateTime
  }

  var date: ISODate
  /// The time, or nil for the start of the day.
  var time: TimeRecord?
  /// Whether the offset was "Z", the UTC designator.
  var hasUTCDesignator = false
  var offset: UTCOffset?
  /// The time zone annotation's identifier.
  var timeZone: String?
  /// The first calendar annotation's value.
  var calendar: String?

  /// ParseISODateTime ( isoString, allowedFormats ) for one format: the
  /// record, or nil where the specification throws a RangeError.
  static func parse(_ text: String, as goal: Goal) -> ISODateTimeParse? {
    guard var scanner = ISOStringScanner(text) else { return nil }
    return scanner.isoDateTime(goal)
  }
}

extension ISOStringScanner {
  /// The production of `goal` up to the end of the string.
  mutating func isoDateTime(_ goal: ISODateTimeParse.Goal) -> ISODateTimeParse? {
    guard let date = date(), date.isValid else { return nil }
    var result = ISODateTimeParse(date: date)
    if consume(anyOf: "Tt ") {
      guard let time = time() else { return nil }
      result.time = time
      if goal != .dateTime, consume(anyOf: "Zz") {
        result.hasUTCDesignator = true
      } else if peek() == UInt8(ascii: "+") || peek() == UInt8(ascii: "-") {
        guard let offset = utcOffset(subMinutePrecision: true) else { return nil }
        result.offset = offset
      }
    }
    if goal == .instant, !result.hasUTCDesignator, result.offset == nil { return nil }
    result.timeZone = timeZoneAnnotation()
    if goal == .zonedDateTime, result.timeZone == nil { return nil }
    guard let calendar = calendarAnnotation(), isAtEnd else { return nil }
    result.calendar = calendar
    return result
  }

  /// Date: a year, a month, and a day, extended ("2020-01-31") or basic
  /// ("20200131").
  mutating func date() -> ISODate? {
    guard let year = year() else { return nil }
    let isExtended = consume("-")
    guard let month = digits(2) else { return nil }
    if isExtended, !consume("-") { return nil }
    guard let day = digits(2) else { return nil }
    return ISODate(year: year, month: month, day: day)
  }

  /// DateYear: four digits, or a sign and six digits other than
  /// "-000000".
  mutating func year() -> Int? {
    guard consume(anyOf: "+-") else { return digits(4) }
    let isNegative = bytes[position - 1] == UInt8(ascii: "-")
    guard let value = digits(6), !(isNegative && value == 0) else { return nil }
    return isNegative ? -value : value
  }

  /// Annotations: the value of the first "u-ca" key, if any (inside an
  /// Optional), or nil when an annotation is malformed, a second calendar
  /// conflicts with a critical one, or an unknown key is critical.
  mutating func calendarAnnotation() -> String?? {
    var calendar: String?
    var isCritical = false
    while peek() == UInt8(ascii: "[") {
      guard let annotation = annotation() else { return nil }
      if annotation.key == "u-ca" {
        if calendar == nil {
          calendar = annotation.value
          isCritical = annotation.isCritical
        } else if annotation.isCritical || isCritical {
          return nil
        }
      } else if annotation.isCritical {
        return nil
      }
    }
    return .some(calendar)
  }
}
