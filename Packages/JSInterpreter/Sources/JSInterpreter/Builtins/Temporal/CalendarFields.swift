import Intl
import JSHeap

/// A Calendar Fields Record for a date, each field nil when unset.
///
/// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-calendar-fields-records>
struct CalendarFields {
  var era: String?
  var eraYear: Double?
  var year: Double?
  var month: Double?
  var monthCode: String?
  var day: Double?
  /// The time fields, largest first, as `TimeRecord.fieldNames`.
  var time = [Double?](repeating: nil, count: 6)
  /// A UTC offset string, as written.
  var offset: String?
  var timeZone: TemporalTimeZone?

  /// ISODateToFields: a date's fields, and the time's when there is one.
  init(_ date: ISODate, time: TimeRecord? = nil) {
    year = Double(date.year)
    month = Double(date.month)
    monthCode = date.monthCode
    day = Double(date.day)
    if let time { self.time = time.values.map { Double($0) } }
  }

  /// ISODateToFields in a calendar other than ISO 8601's: the year, month
  /// code, and day, and the time's fields when there is one.
  init(_ date: ISODate, calendar: String, time: TimeRecord? = nil) {
    guard calendar != "iso8601" else {
      self.init(date, time: time)
      return
    }
    self.init()
    let calendarDate = date.calendarDate(calendar)
    year = Double(calendarDate.year)
    monthCode = calendarDate.monthCode
    day = Double(calendarDate.day)
    if let time { self.time = time.values.map { Double($0) } }
  }

  init() {}

  /// The time fields, those unset 0.
  var timeValues: [Double] { time.map { $0 ?? 0 } }

  /// CalendarMergeFields: the fields `partial` sets replace these, a month
  /// or month code replacing both, and in a calendar with eras an era,
  /// era year, or year replacing all three.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-calendarmergefields>
  func merging(_ partial: CalendarFields, calendar: String = "iso8601") -> CalendarFields {
    var merged = self
    if partial.month != nil || partial.monthCode != nil {
      merged.month = partial.month
      merged.monthCode = partial.monthCode
    }
    let replacesYear = partial.era != nil || partial.eraYear != nil || partial.year != nil
    if replacesYear, CalendarSystem(calendar)?.supportsEras == true {
      merged.era = partial.era
      merged.eraYear = partial.eraYear
      merged.year = partial.year
    }
    merged.year = partial.year ?? merged.year
    merged.day = partial.day ?? day
    merged.time = zip(partial.time, time).map { $0 ?? $1 }
    merged.offset = partial.offset ?? offset
    return merged
  }
}

extension JSRuntime {
  /// PrepareCalendarFields for the date fields `dateNames` (by default
  /// day, month, monthCode, and year, with era and eraYear where the
  /// calendar has eras and the year is asked for), and with
  /// `includesTime` the time's, and `zoneNames` (offset, timeZone), all
  /// read in alphabetical order; with `isPartial`, a TypeError when there
  /// is none, and with `requiresTimeZone`, one when there is no time zone.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-preparecalendarfields>
  mutating func calendarFields(
    _ item: JSObject, calendar: String = "iso8601",
    dateNames: [String] = ["day", "month", "monthCode", "year"],
    includesTime: Bool = false, zoneNames: [String] = [], requiresTimeZone: Bool = false,
    isPartial: Bool
  ) throws(JSThrow) -> CalendarFields {
    var fields = CalendarFields()
    var names = dateNames + zoneNames
    if dateNames.contains("year"), CalendarSystem(calendar)?.supportsEras == true {
      names += ["era", "eraYear"]
    }
    if includesTime { names += TimeRecord.fieldNames }
    var isEmpty = true
    for name in names.sorted() {
      let value = try get(item, heap.propertyKey(name), receiver: .object(item))
      guard !value.isUndefined else {
        if requiresTimeZone, name == "timeZone" {
          throw makeError(.typeError, "timeZone is required")
        }
        continue
      }
      isEmpty = false
      switch name {
      case "day": fields.day = try toPositiveIntegerWithTruncation(value)
      case "era": fields.era = heap.repairedSwiftString(of: try toString(value))
      case "eraYear": fields.eraYear = try toIntegerWithTruncation(value)
      case "month": fields.month = try toPositiveIntegerWithTruncation(value)
      case "monthCode": fields.monthCode = try toMonthCode(value)
      case "year": fields.year = try toIntegerWithTruncation(value)
      case "offset": fields.offset = try toOffsetString(value)
      case "timeZone": fields.timeZone = try toTemporalTimeZone(value)
      default:
        let index = TimeRecord.fieldNames.firstIndex(of: name) ?? 0
        fields.time[index] = try toIntegerWithTruncation(value)
      }
    }
    if isPartial, isEmpty {
      throw makeError(.typeError, "A Temporal-like object must have at least one field")
    }
    return fields
  }

  /// CalendarDateFromFields in the ISO 8601 calendar: the fields resolved
  /// and regulated into a date within the limits.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-calendardatefromfields>
  mutating func isoDate(from fields: CalendarFields, isConstrained: Bool) throws(JSThrow)
    -> ISODate
  {
    guard let year = fields.year else { throw makeError(.typeError, "year is required") }
    guard let day = fields.day else { throw makeError(.typeError, "day is required") }
    let month = try resolvedMonth(fields)
    guard
      let date = ISODate.regulated(
        year: Self.clampedInteger(year), month: Self.clampedInteger(month),
        day: Self.clampedInteger(day), isConstrained: isConstrained),
      date.isWithinLimits
    else { throw makeError(.rangeError, "The date is out of range") }
    return date
  }

  /// CalendarResolveFields' month for the ISO 8601 calendar: the month,
  /// or the one the month code names, which must agree.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-calendarresolvefields>
  mutating func resolvedMonth(_ fields: CalendarFields) throws(JSThrow) -> Double {
    guard let monthCode = fields.monthCode else {
      guard let month = fields.month else {
        throw makeError(.typeError, "month or monthCode is required")
      }
      return month
    }
    let digits = monthCode.utf8.dropFirst()
    guard monthCode.utf8.count == 3, let number = Int(String(decoding: digits, as: UTF8.self)),
      (1...12).contains(number)
    else { throw makeError(.rangeError, "\(monthCode) is not a month code of the calendar") }
    if let month = fields.month, month != Double(number) {
      throw makeError(.rangeError, "month and monthCode do not agree")
    }
    return Double(number)
  }

  /// ToMonthCode: a string of the form "M01" or "M01L", not "M00".
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-tomonthcode>
  private mutating func toMonthCode(_ value: JSValue) throws(JSThrow) -> String {
    guard let string = try toPrimitive(value, preferring: .string).string else {
      throw makeError(.typeError, "monthCode must be a string")
    }
    let code = heap.repairedSwiftString(of: string)
    let bytes = Array(code.utf8)
    let isLeap = bytes.count == 4 && bytes[3] == UInt8(ascii: "L")
    guard bytes.count == 3 || isLeap, bytes[0] == UInt8(ascii: "M"),
      ISOStringScanner.isDigit(bytes[1]), ISOStringScanner.isDigit(bytes[2]),
      isLeap || bytes[1...2] != [0x30, 0x30]
    else { throw makeError(.rangeError, "\(code) is not a month code") }
    return code
  }

  /// ToOffsetString: a string that is a UTC offset, to sub-minute
  /// precision.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-temporal-tooffsetstring>
  private mutating func toOffsetString(_ value: JSValue) throws(JSThrow) -> String {
    guard let string = try toPrimitive(value, preferring: .string).string else {
      throw makeError(.typeError, "offset must be a string")
    }
    let text = heap.repairedSwiftString(of: string)
    guard var scanner = ISOStringScanner(text), scanner.utcOffset(subMinutePrecision: true) != nil,
      scanner.isAtEnd
    else { throw makeError(.rangeError, "\(text) is not a UTC offset") }
    return text
  }

  /// ToPositiveIntegerWithTruncation.
  ///
  /// Temporal: <https://tc39.es/proposal-temporal/#sec-topositiveintegerwithtruncation>
  mutating func toPositiveIntegerWithTruncation(_ value: JSValue) throws(JSThrow) -> Double {
    let integer = try toIntegerWithTruncation(value)
    guard integer > 0 else { throw makeError(.rangeError, "\(display(value)) is not positive") }
    return integer
  }

  /// An integral Number as an Int, clamped far beyond every field's range
  /// so that the conversion cannot trap.
  static func clampedInteger(_ value: Double) -> Int {
    Int(min(max(value, -1e15), 1e15))
  }
}
