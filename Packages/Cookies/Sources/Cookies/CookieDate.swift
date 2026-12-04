import Foundation

/// A cookie-date: the value of an `Expires` attribute, parsed by the
/// algorithm of RFC 6265bis (draft-ietf-httpbis-rfc6265bis-22) section 5.1.1.
struct CookieDate: Equatable {
  /// The values the date-tokens set, each by the first token that matches.
  private struct Fields {
    var time: TimeOfDay?
    var dayOfMonth: Int?
    var month: Int?
    var year: Int?

    /// Step 2.
    mutating func read(_ token: ArraySlice<UInt8>) {
      if time == nil, let parsed = CookieDateToken.time(token) {
        time = parsed
      } else if dayOfMonth == nil, let parsed = CookieDateToken.number(token, digits: 1...2) {
        dayOfMonth = parsed
      } else if month == nil, let parsed = CookieDateToken.month(token) {
        month = parsed
      } else if year == nil, let parsed = CookieDateToken.number(token, digits: 2...4) {
        year = parsed
      }
    }

    /// Steps 3 to 6.
    func resolvedDate() -> Date? {
      guard let time, let dayOfMonth, let month, var year else { return nil }

      if (70...99).contains(year) {
        year += 1900
      } else if (0...69).contains(year) {
        year += 2000
      }
      guard (1...31).contains(dayOfMonth), year >= 1601 else { return nil }
      guard time.hour <= 23, time.minute <= 59, time.second <= 59 else { return nil }
      guard dayOfMonth <= CivilDate.daysIn(month: month, year: year) else { return nil }

      let days = CivilDate.daysSince1970(year: year, month: month, day: dayOfMonth)
      let seconds = days * 86_400 + time.hour * 3_600 + time.minute * 60 + time.second

      return Date(timeIntervalSince1970: TimeInterval(seconds))
    }
  }

  /// The instant the date names, in UTC.
  let date: Date

  /// Parses `bytes` as a cookie-date, or returns nil when the algorithm fails.
  init?(parsing bytes: [UInt8]) {
    var fields = Fields()
    for token in bytes.split(whereSeparator: Self.isDelimiter) {
      fields.read(token)
    }
    guard let date = fields.resolvedDate() else { return nil }

    self.date = date
  }

  /// Step 1's delimiter = %x09 / %x20-2F / %x3B-40 / %x5B-60 / %x7B-7E
  private static func isDelimiter(_ byte: UInt8) -> Bool {
    switch byte {
    case 0x09, 0x20...0x2F, 0x3B...0x40, 0x5B...0x60, 0x7B...0x7E: true
    default: false
    }
  }
}
