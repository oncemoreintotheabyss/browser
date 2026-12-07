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
    let date = headerList.get("Date").flatMap { HTTPDate.parse($0, now: now) } ?? entry.responseTime
    lifetime = Self.lifetime(headerList, status: entry.status, date: date, now: now)
    currentAge = Self.currentAge(headerList, entry: entry, date: date, now: now)
  }

  /// Section 4.2.1: `max-age`, else `Expires` minus `Date`, else a heuristic (section 4.2.2):
  /// a tenth of the time since `Last-Modified`, for a status that allows one or a `public`
  /// response. An invalid or repeated `max-age`, or an invalid `Expires`, is a lifetime of 0.
  static func lifetime(_ headerList: HeaderList, status: Int, date: Date, now: Date) -> Int {
    let cacheControl = CacheControl(headerList)
    if cacheControl.contains("max-age") {
      guard !cacheControl.duplicated.contains("max-age"),
        let maxAge = cacheControl.seconds("max-age")
      else { return 0 }
      return maxAge
    }
    if let expires = headerList.get("Expires") {
      guard let expiry = HTTPDate.parse(expires, now: now) else { return 0 }
      return max(0, seconds(expiry.timeIntervalSince(date)))
    }
    let isHeuristic = heuristicallyCacheable.contains(status) || cacheControl.contains("public")
    let lastModified = headerList.get("Last-Modified").flatMap { HTTPDate.parse($0, now: now) }
    if isHeuristic, let lastModified {
      return max(0, seconds(date.timeIntervalSince(lastModified) / 10))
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
    return seconds(correctedInitialAge + residentTime)
  }

  /// Whole seconds, at most 2^31 (section 1.2.2's largest delta-seconds), 0 for what is not a
  /// number.
  static func seconds(_ interval: TimeInterval) -> Int {
    guard interval.isFinite else { return interval > 0 ? Int(Int32.max) : 0 }
    return Int(min(max(interval, -Double(Int32.max)), Double(Int32.max)).rounded(.down))
  }

  /// `Age`'s delta-seconds (RFC 9111 section 5.1); of a list, the first.
  static func ageSeconds(_ value: String) -> Int? {
    let first = value.split(separator: ",").first.map {
      $0.trimmingCharacters(in: .whitespaces)
    }
    return first.flatMap(CacheControl.deltaSeconds)
  }
}
