import Foundation

@testable import HTTPCache

/// `lib/header-fixup.mjs` and `lib/utils.mjs`'s `httpDate`: a header whose value is a number
/// is a date that many seconds from the server's clock, in milliseconds since 1970.
enum CacheTestDates {
  static let dateHeaders: Set<String> = [
    "date", "expires", "last-modified", "if-modified-since", "if-unmodified-since",
  ]
  static let locationHeaders: Set<String> = ["location", "content-location"]

  /// `httpDate(now, deltaSecs, format)`: an IMF-fixdate, or an RFC 850 date.
  static func httpDate(serverNow: Int, delta: Int, isRFC850: Bool) -> String {
    let instant = Date(timeIntervalSince1970: Double(serverNow / 1000 + delta))
    guard isRFC850 else { return HTTPDate.format(instant) }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "GMT")!
    let parts = calendar.dateComponents(
      [.year, .month, .day, .hour, .minute, .second, .weekday], from: instant)
    let days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    let months = [
      "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
    ]
    let year = String(parts.year ?? 1970).suffix(2)
    let time = [parts.hour, parts.minute, parts.second].map { pad($0 ?? 0) }
    return
      "\(days[(parts.weekday ?? 1) - 1]), \(pad(parts.day ?? 1))-\(months[(parts.month ?? 1) - 1])-"
      + "\(year) \(time.joined(separator: ":")) GMT"
  }

  private static func pad(_ number: Int) -> String {
    number < 10 ? "0\(number)" : String(number)
  }

  /// `fixupHeader(header, respHeaders, reqConfig)`: the header's value with a number made a
  /// date, and a location made a URL under the server's base when `magic_locations` is set.
  static func fixup(
    name: String,
    value: JSONValue,
    serverNow: Int?,
    baseURL: String?,
    config: CacheTestRequest
  ) -> String {
    let lowercased = name.lowercased()
    if dateHeaders.contains(lowercased), let delta = value.int {
      let rfc850 = (config["rfc850date"]?.array ?? []).contains { $0.string == lowercased }
      return httpDate(serverNow: serverNow ?? 0, delta: delta, isRFC850: rfc850)
    }
    if locationHeaders.contains(lowercased), config.flag("magic_locations") {
      let base = baseURL ?? "undefined"
      return value.text.isEmpty ? base : "\(base)/\(value.text)"
    }
    return value.text
  }
}
