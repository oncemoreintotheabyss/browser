import Foundation

/// HTTP's date formats (RFC 9110 section 5.6.7): a recipient parses all three,
/// `Sun, 06 Nov 1994 08:49:37 GMT` (IMF-fixdate), `Sunday, 06-Nov-94 08:49:37 GMT` (RFC 850),
/// and `Sun Nov  6 08:49:37 1994` (asctime). Anything else is not a date.
///
/// https://www.rfc-editor.org/rfc/rfc9110#section-5.6.7
enum HTTPDate {
  private static let months = [
    "jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec",
  ]

  /// The date `text` names, or `nil`. Words are separated by exactly one space, but for
  /// asctime's space-padded day. `GMT` and month names are matched case-insensitively, as
  /// browsers do. `now` places RFC 850's two-digit year.
  static func parse(_ text: String, now: Date = Date()) -> Date? {
    let words = text.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
    if words.count == 6, words[0].hasSuffix(","), words[5].lowercased() == "gmt" {
      return date(day: words[1], month: words[2], year: words[3], time: words[4])
    }
    if words.count == 4, words[0].hasSuffix(","), words[3].lowercased() == "gmt" {
      let parts = words[1].split(separator: "-", omittingEmptySubsequences: false).map(String.init)
      guard parts.count == 3, parts[2].count == 2, let twoDigits = Int(parts[2]) else {
        return nil
      }
      let year = fullYear(twoDigits, now: now)
      return date(day: parts[0], month: parts[1], year: String(year), time: words[2])
    }
    // asctime: `Sun Nov  6 08:49:37 1994` or `Sun Nov 16 08:49:37 1994`.
    let asctime = words.filter { !$0.isEmpty }
    if asctime.count == 5, words.count == (asctime[2].count == 1 ? 6 : 5) {
      return date(day: asctime[2], month: asctime[1], year: asctime[4], time: asctime[3])
    }
    return nil
  }

  /// RFC 9110 section 5.6.7: a two-digit year that would be more than 50 years in the future
  /// is the most recent past year with those digits.
  static func fullYear(_ twoDigits: Int, now: Date) -> Int {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "GMT")!
    let thisYear = calendar.component(.year, from: now)
    var year = thisYear - thisYear % 100 + twoDigits
    if year > thisYear + 50 { year -= 100 }
    return year
  }

  /// `date` as an IMF-fixdate, the format a sender uses.
  static func format(_ date: Date) -> String {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "GMT")!
    let parts = calendar.dateComponents(
      [.year, .month, .day, .hour, .minute, .second, .weekday], from: date)
    let weekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    let weekday = weekdays[(parts.weekday ?? 1) - 1]
    let month = months[(parts.month ?? 1) - 1].capitalized
    let day = twoDigits(parts.day ?? 1)
    let time = [parts.hour, parts.minute, parts.second].map { twoDigits($0 ?? 0) }
    return "\(weekday), \(day) \(month) \(parts.year ?? 1970) \(time.joined(separator: ":")) GMT"
  }

  private static func twoDigits(_ number: Int) -> String {
    number < 10 ? "0\(number)" : String(number)
  }

  private static func date(day: String, month: String, year: String, time: String) -> Date? {
    let clock = time.split(separator: ":", omittingEmptySubsequences: false)
    guard day.count <= 2, year.count == 4, clock.count == 3, clock.allSatisfy({ $0.count == 2 }),
      let monthIndex = months.firstIndex(of: month.lowercased()),
      let dayNumber = Int(day), let yearNumber = Int(year),
      let hour = Int(clock[0]), let minute = Int(clock[1]), let second = Int(clock[2]),
      (1...31).contains(dayNumber), hour < 24, minute < 60, second < 61
    else { return nil }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "GMT")!
    let components = DateComponents(
      year: yearNumber, month: monthIndex + 1, day: dayNumber,
      hour: hour, minute: minute, second: second)
    return calendar.date(from: components)
  }
}
