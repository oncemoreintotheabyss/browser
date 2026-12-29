import Cookies
import Foundation
import WebURL

@testable import CookiesTestSupport

/// A store under test, its clock, and shorthands for setting and reading cookies.
struct StoreHarness {
  let store: any SynchronousCookieStore & ObservableCookieStore
  let clock: ManualClock
  private let directory: TemporaryDirectory?

  /// An in-memory store.
  init(limits: CookieStoreLimits = CookieStoreLimits()) {
    clock = ManualClock()
    store = InMemoryCookieStore(clock: clock, limits: limits)
    directory = nil
  }

  /// A store of `kind`; an SQLite one in a temporary folder that lives as long as the harness.
  init(_ kind: StoreKind, limits: CookieStoreLimits = CookieStoreLimits()) throws {
    let directory = try TemporaryDirectory()
    clock = ManualClock()
    store = try kind.makeStore(clock: clock, limits: limits, directory: directory)
    self.directory = directory
  }

  static func request(
    _ url: String,
    _ sameSiteStatus: SameSiteStatus = .sameSite,
    api: CookieAPI = .http,
    method: String = "GET",
    isTopLevelNavigation: Bool = false
  ) -> CookieRequest {
    CookieRequest(
      url: WebURL(url)!,
      sameSiteStatus: sameSiteStatus,
      api: api,
      method: method,
      isTopLevelNavigation: isTopLevelNavigation
    )
  }

  /// Receives each header from a same-site HTTP response to `url`.
  @discardableResult
  func set(_ url: String, _ headers: String...) async throws -> [Cookie?] {
    var stored: [Cookie?] = []
    for header in headers {
      stored.append(try await store.receive(setCookie: header, for: Self.request(url)))
    }
    return stored
  }

  /// The cookie-string for a same-site HTTP request to `url`.
  func cookies(_ url: String) async throws -> String {
    try await store.cookieString(for: Self.request(url))
  }
}
