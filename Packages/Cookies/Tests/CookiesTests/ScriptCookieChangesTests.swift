import Cookies
import Foundation
import Testing
import WebURL

@testable import CookiesTestSupport

/// The observable changes for a global's URL and the lists its `change` event carries
/// (https://cookiestore.spec.whatwg.org/#process-cookie-changes).
struct ScriptCookieChangesTests {
  private let scripts = ScriptCookieStore(
    store: InMemoryCookieStore(clock: ManualClock()), url: WebURL("https://example.com/dir/page")!)

  private func cookie(
    _ name: String, value: String = "1", domain: String = "example.com", path: String = "/",
    isHTTPOnly: Bool = false
  ) -> Cookie {
    let now = Date(timeIntervalSince1970: 1_700_000_000)
    return Cookie(
      name: name, value: value, expiryTime: now.addingTimeInterval(60), domain: domain,
      path: path, creationTime: now, lastAccessTime: now, isPersistent: true, isHostOnly: true,
      isSecureOnly: false, isHTTPOnly: isHTTPOnly, sameSite: .lax)
  }

  @Test func changedCookiesComeWithTheirValuesAndDeletedOnesWithTheirNames() {
    let lists = scripts.changeLists(for: [
      CookieChange(kind: .changed, cookie: cookie("a", value: "1")),
      CookieChange(kind: .deleted, cookie: cookie("b", value: "2")),
    ])
    #expect(lists?.changed == [CookieListItem(name: "a", value: "1")])
    #expect(lists?.deleted == ["b"])
  }

  @Test func onlyCookiesTheGlobalsURLWouldRetrieveAreObservable() {
    let lists = scripts.changeLists(for: [
      CookieChange(kind: .changed, cookie: cookie("other", domain: "other.example")),
      CookieChange(kind: .changed, cookie: cookie("path", path: "/elsewhere")),
      CookieChange(kind: .changed, cookie: cookie("http", isHTTPOnly: true)),
      CookieChange(kind: .changed, cookie: cookie("seen", path: "/dir")),
    ])
    #expect(lists?.changed.map(\.name) == ["seen"])
  }

  @Test func noObservableChangeIsNoEvent() {
    let change = CookieChange(kind: .changed, cookie: cookie("http", isHTTPOnly: true))
    #expect(scripts.changeLists(for: [change]) == nil)
  }
}
