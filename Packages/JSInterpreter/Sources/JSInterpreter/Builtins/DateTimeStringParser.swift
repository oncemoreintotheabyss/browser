/// Reads the Date Time String Format: `YYYY`, `YYYY-MM`, or `YYYY-MM-DD`
/// (the year may be `+YYYYYY` or `-YYYYYY`), optionally followed by
/// `THH:mm`, `:ss`, `.sss`, and `Z` or `+HH:mm`. Every field is checked
/// against its range; anything else is not this format.
///
/// ECMA-262 section 21.4.1.32: <https://tc39.es/ecma262/#sec-date-time-string-format>
struct DateTimeStringParser {
  /// What a string in the format says.
  struct Result {
    /// Year, month from 0, date, hours, minutes, seconds, milliseconds.
    var fields: [Double]
    /// The UTC offset in milliseconds, or nil for local time.
    var offset: Double?
  }

  private let bytes: [UInt8]
  private var position = 0

  init(_ string: String) {
    bytes = Array(string.utf8)
  }

  /// The fields of the string, or nil if it is not in the format.
  mutating func parse() -> Result? {
    guard let year = parseYear() else { return nil }
    var fields: [Double] = [year, 0, 1, 0, 0, 0, 0]
    if skip("-") {
      guard let month = digits(2), (1...12).contains(month) else { return nil }
      fields[1] = month - 1
      if skip("-") {
        guard let date = digits(2), date >= 1, date <= TimeValue.daysInMonth(year, month)
        else { return nil }
        fields[2] = date
      }
    }
    // A date-only form is UTC; a date-time form without an offset is local.
    var offset: Double? = 0
    if skip("T") {
      guard parseTime(&fields) else { return nil }
      let offsetStart = position
      offset = parseOffset()
      // An offset that does not read (`-07`) is no offset, and leaves its
      // text unread.
      if offset == nil { position = offsetStart }
      if offset == nil && position < bytes.count { return nil }
    }
    return position == bytes.count ? Result(fields: fields, offset: offset) : nil
  }

  /// `YYYY`, or a sign and six digits; `-000000` is not a year.
  private mutating func parseYear() -> Double? {
    if skip("+") { return digits(6) }
    if skip("-") {
      guard let year = digits(6), year != 0 else { return nil }
      return -year
    }
    return digits(4)
  }

  /// `HH:mm`, then optionally `:ss` and a fraction; `24:00` only as
  /// midnight at the end of the day.
  private mutating func parseTime(_ fields: inout [Double]) -> Bool {
    guard let hour = digits(2), skip(":"), let minute = digits(2), hour <= 24, minute <= 59
    else { return false }
    fields[3] = hour
    fields[4] = minute
    if skip(":") {
      guard let second = digits(2), second <= 59 else { return false }
      fields[5] = second
      if skip(".") {
        guard let millisecond = fraction() else { return false }
        fields[6] = millisecond
      }
    }
    return hour < 24 || fields[4...6].allSatisfy { $0 == 0 }
  }

  /// `Z` or `+HH:mm` as milliseconds, or nil if neither is next.
  private mutating func parseOffset() -> Double? {
    if skip("Z") { return 0 }
    let sign: Double
    if skip("+") {
      sign = 1
    } else if skip("-") {
      sign = -1
    } else {
      return nil
    }
    guard let hour = digits(2), skip(":"), let minute = digits(2), hour <= 23, minute <= 59
    else { return nil }
    return sign * (hour * TimeValue.msPerHour + minute * TimeValue.msPerMinute)
  }

  /// One or more digits after the decimal point, as whole milliseconds.
  private mutating func fraction() -> Double? {
    let start = position
    var millisecond = 0.0
    var scale = 100.0
    while position < bytes.count, let digit = digitValue(bytes[position]) {
      millisecond += digit * scale
      scale /= 10
      position += 1
    }
    return position > start ? millisecond.rounded(.down) : nil
  }

  /// Exactly `count` decimal digits as a number.
  private mutating func digits(_ count: Int) -> Double? {
    guard position + count <= bytes.count else { return nil }
    var value = 0.0
    for byte in bytes[position..<position + count] {
      guard let digit = digitValue(byte) else { return nil }
      value = value * 10 + digit
    }
    position += count
    return value
  }

  private mutating func skip(_ character: Unicode.Scalar) -> Bool {
    guard position < bytes.count, bytes[position] == UInt8(ascii: character) else { return false }
    position += 1
    return true
  }

  private func digitValue(_ byte: UInt8) -> Double? {
    (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte)
      ? Double(byte - UInt8(ascii: "0")) : nil
  }
}
