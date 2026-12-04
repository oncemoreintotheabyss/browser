import Fetch
import Foundation

/// How fresh a stored response is at a moment (RFC 9111 section 4.2): its freshness lifetime
/// and its current age, in seconds.
///
/// https://www.rfc-editor.org/rfc/rfc9111#section-4.2
struct Freshness: Sendable, Equatable {
  /// Status codes a cache may give a heuristic freshness lifetime (RFC 9110 section 15.1).
  static let heuristicallyCacheable: Set<Int> = [
    200, 203, 204, 206, 300, 301, 308, 404, 405, 410, 414, 501,
  ]

  var lifetime: Int
  var currentAge: Int

  var isFresh: Bool { lifetime > currentAge }

  init(lifetime: Int, currentAge: Int) {
    self.lifetime = lifetime
    self.currentAge = currentAge
  }

  init(_ entry: CacheEntry, now: Date) {
    let headerList = entry.headerList
    let date = headerList.get("Date").flatMap(HTTPDate.parse) ?? entry.responseTime
    lifetime = Self.lifetime(headerList, status: entry.status, date: date)
    currentAge = Self.currentAge(headerList, entry: entry, date: date, now: now)
  }

  /// Section 4.2.1: `max-age`, else `Expires` minus `Date`, else a heuristic (section 4.2.2):
  /// a tenth of the time since `Last-Modified`, for a status that allows one or a `public`
  /// response. An invalid or repeated `max-age`, or an invalid `Expires`, is a lifetime of 0.
  static func lifetime(_ headerList: HeaderList, status: Int, date: Date) -> Int {
    let cacheControl = CacheControl(headerList)
    if cacheControl.contains("max-age") {
      guard !cacheControl.duplicated.contains("max-age"),
        let maxAge = cacheControl.seconds("max-age")
      else { return 0 }
      return maxAge
    }
    if let expires = headerList.get("Expires") {
      guard let expiry = HTTPDate.parse(expires) else { return 0 }
      return max(0, Int(expiry.timeIntervalSince(date).rounded(.down)))
    }
    let isHeuristic = heuristicallyCacheable.contains(status) || cacheControl.contains("public")
    if isHeuristic, let lastModified = headerList.get("Last-Modified").flatMap(HTTPDate.parse) {
      return max(0, Int(date.timeIntervalSince(lastModified) / 10))
    }
    return 0
  }

  /// Section 4.2.3: the age the response had when received, corrected for the time the
  /// request took, plus the time it has been stored.
  static func currentAge(_ headerList: HeaderList, entry: CacheEntry, date: Date, now: Date)
    -> Int
  {
    let ageValue = headerList.get("Age").flatMap(ageSeconds) ?? 0
    let apparentAge = max(0, entry.responseTime.timeIntervalSince(date))
    let responseDelay = entry.responseTime.timeIntervalSince(entry.requestTime)
    let correctedAgeValue = Double(ageValue) + responseDelay
    let correctedInitialAge = max(apparentAge, correctedAgeValue)
    let residentTime = now.timeIntervalSince(entry.responseTime)
    return Int((correctedInitialAge + residentTime).rounded(.down))
  }

  /// `Age`'s delta-seconds (RFC 9111 section 5.1); of a list, the first.
  static func ageSeconds(_ value: String) -> Int? {
    let first = value.split(separator: ",").first.map {
      $0.trimmingCharacters(in: .whitespaces)
    }
    guard let first, !first.isEmpty, first.utf8.allSatisfy({ (48...57).contains($0) }) else {
      return nil
    }
    return Int(first) ?? Int(Int32.max)
  }
}
