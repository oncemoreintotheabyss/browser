import Intl
import JSHeap

/// A Temporal object as Intl.DateTimeFormat formats it: its kind, and the
/// time to write, in milliseconds since the epoch. A plain object's time is
/// its wall-clock date and time read as UTC, and it is written in UTC, so
/// that no time zone moves it.
struct TemporalFormattable {
  let kind: DateTimeFormatTemporalKind
  let epochMilliseconds: Double
}

extension DateTimeFormatRecord {
  /// The options a kind of Temporal object is written by, or nil where the
  /// DateTimeFormat shows nothing of that kind.
  ///
  /// ECMA-402 with Temporal, CreateDateTimeFormat's Temporal formats and
  /// GetDateTimeFormat: <https://tc39.es/proposal-temporal/#sec-getdatetimeformat>
  func temporalOptions(_ kind: DateTimeFormatTemporalKind) -> DateTimeFormatOptions? {
    var result = options
    if kind != .instant { result.timeZone = "UTC" }
    guard options.dateStyle != nil || options.timeStyle != nil else {
      guard let components = kind.components(from: requested) else { return nil }
      result.components = components
      return result
    }
    guard kind.acceptsStyles(dateStyle: options.dateStyle, timeStyle: options.timeStyle) else {
      return nil
    }
    switch kind {
    case .instant, .plainDateTime: break
    case .plainDate, .plainMonthDay, .plainYearMonth: result.timeStyle = nil
    case .plainTime: result.dateStyle = nil
    }
    let shown = DateTimeFormat(result).resolvedComponents
    let kept = shown.keeping(kind.styleFields)
    guard kept != shown else { return result }
    result.dateStyle = nil
    result.timeStyle = nil
    result.components = kept
    return result
  }
}

extension JSRuntime {
  /// The Temporal object a `format` argument is, or nil for anything else,
  /// which is formatted as a time value; a TypeError for a ZonedDateTime,
  /// and a RangeError for a calendar the DateTimeFormat does not write.
  ///
  /// ECMA-402 with Temporal, HandleDateTimeValue: <https://tc39.es/proposal-temporal/#sec-temporal-handledatetimevalue>
  mutating func temporalFormattable(_ value: JSValue, calendar: String) throws(JSThrow)
    -> TemporalFormattable?
  {
    if zonedDateTime(of: value) != nil {
      throw makeError(
        .typeError, "Intl.DateTimeFormat cannot format a ZonedDateTime; use its toLocaleString")
    }
    if let nanoseconds = instantNanoseconds(of: value) {
      return TemporalFormattable(kind: .instant, milliseconds: nanoseconds)
    }
    if let time = plainTime(of: value) {
      return TemporalFormattable(kind: .plainTime, milliseconds: time.nanosecondsSinceMidnight)
    }
    let ownCalendar = calendarID(of: value)
    let dateTime = plainDateTime(of: value)
    let date = plainDate(of: value)
    if dateTime != nil || date != nil, ownCalendar != calendar, ownCalendar != "iso8601" {
      throw makeError(
        .rangeError,
        "The \(ownCalendar) calendar of a Temporal object is not the format's \(calendar)")
    }
    if let dateTime {
      return TemporalFormattable(kind: .plainDateTime, milliseconds: dateTime.epochNanoseconds)
    }
    if let date { return TemporalFormattable(kind: .plainDate, date: date) }
    let yearMonth = isoDate(of: value, .temporalPlainYearMonth)
    let monthDay = isoDate(of: value, .temporalPlainMonthDay)
    guard yearMonth != nil || monthDay != nil else { return nil }
    guard calendar == ownCalendar else {
      throw makeError(
        .rangeError,
        "The \(ownCalendar) calendar of a Temporal object is not the format's \(calendar)")
    }
    if let yearMonth { return TemporalFormattable(kind: .plainYearMonth, date: yearMonth) }
    return monthDay.map { TemporalFormattable(kind: .plainMonthDay, date: $0) }
  }

  /// The parts of a Temporal object, with a TypeError where the
  /// DateTimeFormat shows nothing of its kind. It is not clipped to the
  /// range of Date's time values.
  mutating func formatTemporal(_ record: DateTimeFormatRecord, _ value: TemporalFormattable)
    throws(JSThrow) -> [DateTimeFormatPart]
  {
    guard let options = record.temporalOptions(value.kind) else {
      throw makeError(.typeError, "The format's options show nothing of this Temporal object")
    }
    return DateTimeFormat(options).parts(ofEpochMilliseconds: value.epochMilliseconds)
  }
}

extension TemporalFormattable {
  /// A value whose time is given in nanoseconds, floored to milliseconds.
  init(kind: DateTimeFormatTemporalKind, milliseconds nanoseconds: Int128) {
    let milliseconds = JSRuntime.floorDivide(nanoseconds, 1_000_000)
    self.init(kind: kind, epochMilliseconds: Double(milliseconds))
  }

  /// A value that is a date, at its midnight.
  init(kind: DateTimeFormatTemporalKind, date: ISODate) {
    self.init(kind: kind, epochMilliseconds: Double(date.epochDays) * 86_400_000)
  }
}
