import Foundation
import Testing
import WebURL

@testable import Cookies
@testable import CookiesTestSupport

/// The cookie changes one call to the algorithms makes, as the Cookie Store API counts them:
/// a cookie stored is changed, unless it is evicted at once; a cookie evicted or removed
/// otherwise is deleted; a cookie replaced by one with the same name, domain, and path is not
/// a change of its own; and a call that leaves a cookie as it found it changes nothing.
///
/// https://cookiestore.spec.whatwg.org/#cookie-change
struct CookieChangeRecordingTests {
  private let clock = ManualClock()
  private let table = InMemoryCookieTable()
  private let url = "https://www.example.com/"

  private func jar(limits: CookieStoreLimits = CookieStoreLimits()) -> CookieJar {
    CookieJar(clock: clock, publicSuffixList: .bundled, limits: limits)
  }

  private func request(_ api: CookieAPI = .http) -> CookieRequest {
    CookieRequest(url: WebURL(url)!, sameSiteStatus: .sameSite, api: api)
  }

  /// The changes receiving `setCookie` makes.
  private func receive(
    _ setCookie: String, api: CookieAPI = .http, limits: CookieStoreLimits = CookieStoreLimits()
  ) throws -> [CookieChange] {
    let recording = RecordingCookieTable(table)
    try jar(limits: limits).receive(setCookie: setCookie, for: request(api), in: recording)
    return recording.changes
  }

  private func summary(_ changes: [CookieChange]) -> [String] {
    changes.map { "\($0.kind) \($0.cookie.name)=\($0.cookie.value)" }
  }

  @Test func aStoredCookieIsChanged() throws {
    #expect(summary(try receive("a=1")) == ["changed a=1"])
  }

  @Test func aReplacedCookieIsNotAChangeOfItsOwn() throws {
    try receive("a=1")
    #expect(summary(try receive("a=2")) == ["changed a=2"])
  }

  @Test func storingAnExpiredCookieDeletesIt() throws {
    try receive("a=1")
    #expect(summary(try receive("a=2; Max-Age=0")) == ["deleted a=2"])
  }

  @Test func storingAnExpiredCookieWhereThereIsNoneIsNoChange() throws {
    #expect(try receive("a=1; Max-Age=0").isEmpty)
    #expect(try receive("a=1; Expires=Thu, 01 Jan 1970 00:00:00 GMT").isEmpty)
  }

  @Test func storingACookieAgainUnchangedIsNoChange() throws {
    try receive("a=1; Path=/; Secure")
    clock.advance(by: 1)
    #expect(try receive("a=1; Path=/; Secure").isEmpty)
  }

  @Test(arguments: ["a=1; HttpOnly", "a=1; Secure", "a=1; SameSite=Strict", "a=1; Max-Age=60"])
  func aChangeOfAnAttributeAloneIsAChange(setCookie: String) throws {
    try receive("a=1")
    #expect(summary(try receive(setCookie)) == ["changed a=1"])
  }

  @Test func aCookieEvictedAsSoonAsItIsStoredIsNoChange() throws {
    let limits = CookieStoreLimits(cookiesPerDomain: 0)
    #expect(try receive("a=1", limits: limits).isEmpty)
  }

  @Test func anEvictedCookieIsDeleted() throws {
    let limits = CookieStoreLimits(cookiesPerDomain: 1)
    try receive("a=1", limits: limits)
    clock.advance(by: 1)
    #expect(summary(try receive("b=2", limits: limits)) == ["changed b=2", "deleted a=1"])
  }

  @Test func aCookieThatExpiredIsDeletedByTheNextCall() throws {
    try receive("a=1; Max-Age=10")
    clock.advance(by: 11)
    let recording = RecordingCookieTable(table)
    _ = try jar().cookieString(for: request(), in: recording)
    #expect(summary(recording.changes) == ["deleted a=1"])
  }

  @Test func anIgnoredCookieIsNoChange() throws {
    try receive("a=1; HttpOnly")
    #expect(try receive("a=2", api: .nonHTTP).isEmpty)
  }
}
