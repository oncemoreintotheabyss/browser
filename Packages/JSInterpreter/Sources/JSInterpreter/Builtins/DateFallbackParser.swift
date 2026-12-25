/// Date.parse's implementation-defined fallback for strings outside the
/// Date Time String Format: what `toString` and `toUTCString` produce, and
/// the common `Month day year`, `day Month year`, and `M/D/YYYY` forms,
/// with an optional time, AM or PM, and `GMT+hhmm`. Text in parentheses is
/// skipped.
///
/// ECMA-262 section 21.4.3.2: <https://tc39.es/ecma262/#sec-date.parse>
struct DateFallbackParser {
  /// What the string says: fields as MakeDay and MakeTime take them, and
  /// the UTC offset in milliseconds or nil for local time.
  struct Result {
    var fields: [Double]
    var offset: Double?
  }

  private static let monthPrefixes = [
    "jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec",
  ]
  private static let weekDayPrefixes = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]

  private let scalars: [Unicode.Scalar]
  private var position = 0
  private var year: Double?
  private var month: Double?
  private var day: Double?
  private var time: [Double] = [0, 0, 0, 0]
  private var hasTime = false
  private var offset: Double?
  private var afterMeridiem: Bool?

  init(_ string: String) {
    scalars = Array(string.unicodeScalars)
  }

  /// The fields of the string, or nil if it is not a date this reads.
  mutating func parse() -> Result? {
    while position < scalars.count {
      guard readToken() else { return nil }
    }
    guard let year, let month, let hour = hour() else { return nil }
    let fields = [year, month, day ?? 1, hour, time[1], time[2], time[3]]
    return Result(fields: fields, offset: offset)
  }

  /// The hour after AM or PM, or nil if AM or PM follows an hour past 12.
  private func hour() -> Double? {
    guard let afterMeridiem else { return time[0] }
    guard time[0] <= 12 else { return nil }
    return time[0].truncatingRemainder(dividingBy: 12) + (afterMeridiem ? 12 : 0)
  }

  private mutating func readToken() -> Bool {
    let scalar = scalars[position]
    switch scalar {
    case " ", ",", "\t", "\n", "\r": position += 1
    case "(": skipComment()
    case "+", "-": return readSigned(isNegative: scalar == "-")
    case "0"..."9": return readNumber()
    default:
      guard scalar.properties.isAlphabetic else { return false }
      return readWord()
    }
    return true
  }

  private mutating func skipComment() {
    var depth = 0
    while position < scalars.count {
      if scalars[position] == "(" { depth += 1 }
      if scalars[position] == ")" { depth -= 1 }
      position += 1
      if depth == 0 { return }
    }
  }

  private mutating func readWord() -> Bool {
    var word = ""
    while position < scalars.count, scalars[position].properties.isAlphabetic {
      word.unicodeScalars.append(scalars[position])
      position += 1
    }
    word = word.lowercased()
    let prefix = String(word.prefix(3))
    switch word {
    case "am", "pm":
      afterMeridiem = word == "pm"
    case "gmt", "utc", "ut", "z":
      offset = 0
    default:
      if word.count >= 3, let index = Self.monthPrefixes.firstIndex(of: prefix) {
        guard month == nil else { return false }
        month = Double(index)
      } else if word.count < 3 || !Self.weekDayPrefixes.contains(prefix) {
        return false
      }
    }
    return true
  }

  /// A UTC offset (`+0500`, `-05:00`) after GMT or a time, else a negative
  /// year.
  private mutating func readSigned(isNegative: Bool) -> Bool {
    position += 1
    let start = position
    guard let value = number() else { return false }
    let sign: Double = isNegative ? -1 : 1
    if offset != nil || hasTime {
      var hours = value
      var minutes = 0.0
      if position - start == 4 {
        hours = (value / 100).rounded(.down)
        minutes = value.truncatingRemainder(dividingBy: 100)
      } else if skip(":") {
        guard let minute = number() else { return false }
        minutes = minute
      }
      offset = sign * (hours * TimeValue.msPerHour + minutes * TimeValue.msPerMinute)
      return true
    }
    if position - start >= 4, year == nil, month == nil, skip("-") {
      return readDashedDate(year: sign * value)
    }
    guard isNegative, year == nil else { return false }
    year = -value
    return true
  }

  /// A time (`hh:mm`, `:ss`, `.sss`), a slashed or dashed date, a day, or a
  /// year.
  private mutating func readNumber() -> Bool {
    let start = position
    guard let value = number() else { return false }
    let digitCount = position - start
    if skip(":") { return readTime(hour: value) }
    if skip("/") {
      if digitCount >= 3 || value > 31 { return readSlashedDate(year: value, digitCount) }
      return readSlashedDate(month: value)
    }
    if digitCount >= 4, year == nil, month == nil, skip("-") {
      return readDashedDate(year: value)
    }
    if day == nil && digitCount <= 2 && value >= 1 && value <= 31 {
      day = value
    } else if year == nil {
      year = digitCount <= 2 ? Self.twoDigitYear(value) : value
    } else {
      return false
    }
    return true
  }

  private mutating func readTime(hour: Double) -> Bool {
    guard !hasTime, let minute = number() else { return false }
    hasTime = true
    time = [hour, minute, 0, 0]
    if skip(":") {
      guard let second = number() else { return false }
      time[2] = second
      if skip(".") {
        let start = position
        guard let fraction = number() else { return false }
        let digitCount = position - start
        time[3] = (fraction * pow10(3 - digitCount)).rounded(.down)
      }
    }
    return hour <= 24 && minute <= 59 && time[2] <= 59
  }

  /// `M/D/Y`, the month already read.
  private mutating func readSlashedDate(month value: Double) -> Bool {
    guard month == nil, let date = number(), skip("/") else { return false }
    let yearStart = position
    guard let yearValue = number() else { return false }
    month = value - 1
    day = date
    year = position - yearStart <= 2 ? Self.twoDigitYear(yearValue) : yearValue
    return (1...12).contains(value)
  }

  /// `Y/M/D`, the year already read: one past 31 or of three digits or
  /// more cannot be a month.
  private mutating func readSlashedDate(year value: Double, _ digitCount: Int) -> Bool {
    guard month == nil, year == nil, let monthValue = number(), skip("/"), let date = number()
    else { return false }
    year = digitCount <= 2 ? Self.twoDigitYear(value) : value
    month = monthValue - 1
    day = date
    return (1...12).contains(monthValue) && (1...31).contains(date)
  }

  /// `Y-M-D` with a month and day of one or two digits, the year already
  /// read: the Date Time String Format's date as browsers also read it
  /// before a time separated by a space (`1997-3-8 1:1:1`). A day past the
  /// month's end is rejected, as the format's own parser rejects it.
  private mutating func readDashedDate(year value: Double) -> Bool {
    let monthStart = position
    guard let monthValue = number(), position - monthStart <= 2, skip("-") else { return false }
    let dayStart = position
    guard let date = number(), position - dayStart <= 2 else { return false }
    year = value
    month = monthValue - 1
    day = date
    guard (1...12).contains(monthValue) else { return false }
    return date >= 1 && date <= TimeValue.daysInMonth(value, monthValue)
  }

  /// Years written with two digits: 00 to 49 are 2000 to 2049, 50 to 99
  /// are 1950 to 1999.
  private static func twoDigitYear(_ value: Double) -> Double {
    value < 50 ? 2000 + value : 1900 + value
  }

  private mutating func number() -> Double? {
    let start = position
    var value = 0.0
    while position < scalars.count, ("0"..."9").contains(scalars[position]) {
      value = value * 10 + Double(scalars[position].value - Unicode.Scalar("0").value)
      position += 1
    }
    return position > start ? value : nil
  }

  private mutating func skip(_ scalar: Unicode.Scalar) -> Bool {
    guard position < scalars.count, scalars[position] == scalar else { return false }
    position += 1
    return true
  }

  private func pow10(_ exponent: Int) -> Double {
    var result = 1.0
    if exponent >= 0 {
      for _ in 0..<exponent { result *= 10 }
    } else {
      for _ in 0..<(-exponent) { result /= 10 }
    }
    return result
  }
}
