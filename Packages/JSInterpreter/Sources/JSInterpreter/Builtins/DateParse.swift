/// Parsing a date string into a time value, for `Date.parse` and
/// `new Date(string)`.
extension JSRuntime {
  /// The time value a string names, or NaN: the Date Time String Format
  /// first, then the fallback forms. Without a UTC offset, a date-time is
  /// local time.
  ///
  /// ECMA-262 section 21.4.3.2: <https://tc39.es/ecma262/#sec-date.parse>
  func parseDate(_ string: String) -> Double {
    let trimmed = string.trimmingPrefix(while: \.isWhitespace)
    var isoParser = DateTimeStringParser(String(trimmed))
    if let result = isoParser.parse() {
      return timeValue(fields: result.fields, offset: result.offset)
    }
    var fallbackParser = DateFallbackParser(String(trimmed))
    if let result = fallbackParser.parse() {
      return timeValue(fields: result.fields, offset: result.offset)
    }
    return .nan
  }

  /// TimeClip of the fields at a UTC offset, or in local time.
  private func timeValue(fields: [Double], offset: Double?) -> Double {
    let time = TimeValue.makeDate(fields: fields)
    guard let offset else { return TimeValue.timeClip(utc(time)) }
    return TimeValue.timeClip(time - offset)
  }
}
