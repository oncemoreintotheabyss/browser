import Fetch
import Foundation
import WebURL

@testable import HTTPCache

/// One run of a web-platform-tests `request-cache` test, a port of `request-cache.js`'s
/// `make_test`: the page fetches one URL once per cache mode, through Fetch with a
/// `PrivateCache`, from wptserve's `fetch/api/request/resources/cache.py`; then what the
/// server saw (its `querystate`) is compared with the validators and cache headers each
/// request was expected to carry. Failure messages are upstream's.
struct WPTRequestCacheRun {
  /// The validator the response carries: an `ETag` (`tag`) or a `Last-Modified` (`date`).
  enum Validator: String {
    case tag
    case date
  }

  /// What a request's `fetch()` call was given.
  struct Initial {
    var cacheMode: CacheMode
    var headers: [String: String]
    var mode: RequestMode
  }

  let test: WPTRequestCacheTest
  let validator: Validator
  let page: WebURL
  /// The page's path on wptserve's other subdomain, for a cross-origin redirect.
  let crossOriginPage: WebURL
  let clock = TestClock()
  let network: any HTTPNetwork
  let fetcher: Fetcher
  /// The `ETag` value, or `now` as an HTTP date for `Last-Modified`.
  let identifier: String
  let content = "content-\(UUID().uuidString.lowercased())"
  let uuid = UUID().uuidString.lowercased()

  init(
    _ test: WPTRequestCacheTest, validator: Validator, page: WebURL, crossOriginPage: WebURL,
    network: any HTTPNetwork
  ) {
    self.test = test
    self.validator = validator
    self.page = page
    self.crossOriginPage = crossOriginPage
    self.network = network
    fetcher = Fetcher(network: network, httpCache: PrivateCache(clock: clock))
    identifier =
      validator == .tag ? "0.\(UInt32.random(in: 1...UInt32.max))" : HTTPDate.format(clock.now())
  }

  /// `run_tests`'s name for it.
  var name: String {
    test.name + (validator == .tag ? " with Etag and " : " with Last-Modified and ")
      + "\(test.state) response"
  }

  func run() async throws(CacheTestFailure) {
    let url = makeURL()
    for index in test.requestCache.indices {
      try await fetchAndCheck(url, index: index)
      // Let a background revalidation finish, as the time between a page's fetches does.
      for _ in 0..<1_000 { await Task.yield() }
    }
    try await checkServerState()
  }

  /// `server_state`: what `cache.py` recorded for this run's token, one entry per request,
  /// fetched with `querystate` past the cache; null, when it saw none, is no entries.
  func serverState() async -> [[String: String]] {
    let url = WebURL("resources/cache.py?querystate&token=\(uuid)", base: page)!
    var request = Request(url: url)
    request.client = RequestClient(creationURL: page)
    let response = await Fetcher(network: network).fetch(request)
    let body = (try? await response.body?.allBytes()) ?? []
    let state = try? JSONDecoder().decode([[String: String]]?.self, from: Data(body))
    return (state ?? nil) ?? []
  }

  /// `make_url`: the script's URL with what the server is to answer, and for a redirect,
  /// the URL it redirects to, on the page's origin or another.
  func makeURL() -> WebURL {
    let year = 365.0 * 24 * 60 * 60
    let expires = HTTPDate.format(
      clock.now().addingTimeInterval(test.state == "fresh" ? year : -year))
    var path =
      "resources/cache.py?token=\(uuid)&content=\(content)&\(validator.rawValue)=\(identifier)"
      + "&expires=\(expires)"
    if let vary = test.vary { path += "&vary=\(vary)" }
    if let cacheControl = test.cacheControl { path += "&cache_control=\(cacheControl)" }
    if test.requestHeaders != nil { path += "&ignore" }
    let sansRedirect = WebURL(path, base: page)!
    guard let redirect = test.redirect else { return sansRedirect }
    let target = WebURL(path, base: redirect == "same-origin" ? page : crossOriginPage)!
    let encoded =
      target.serialized.addingPercentEncoding(withAllowedCharacters: Self.uriComponent) ?? ""
    return WebURL("\(sansRedirect.serialized)&redirect=\(encoded)")!
  }

  /// What `encodeURIComponent` leaves as it is.
  static let uriComponent = CharacterSet(
    charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()")

  private func fetchAndCheck(_ url: WebURL, index: Int) async throws(CacheTestFailure) {
    let initial = Initial(
      cacheMode: CacheMode(rawValue: test.requestCache[index]) ?? .default,
      headers: test.requestHeaders?[index] ?? [:],
      mode: test.requestCache[index] == "only-if-cached" ? .sameOrigin : .cors)
    let response = await fetcher.fetch(makeRequest(url, initial))
    let isErrorExpected =
      (test.response?.indices.contains(index) ?? false) && test.response?[index] == "error"
    if response.isNetworkError {
      if isErrorExpected { return }
      throw CacheTestFailure(
        isSetup: false, message: "TypeError: \(response.networkError?.message ?? "")")
    }
    try CacheTestFailure.check(false, !isErrorExpected, "fetch should have been an error")
    let isNotModified = validator == .date && initial.headers["If-Modified-Since"] == identifier
    let expected = isNotModified ? (304, "Not Modified") : (200, "OK")
    try CacheTestFailure.check(
      false, response.status == expected.0 && response.statusMessage == expected.1,
      "assert_array_equals: [\(response.status), \"\(response.statusMessage)\"] is not "
        + "[\(expected.0), \"\(expected.1)\"]")
    let body = String(decoding: (try? await response.body?.allBytes()) ?? [], as: UTF8.self)
    let expectedText = isNotModified ? "" : content
    try CacheTestFailure.check(
      false, body == expectedText, "assert_equals: expected \"\(expectedText)\" but got \"\(body)\""
    )
  }

  private func makeRequest(_ url: WebURL, _ initial: Initial) -> Request {
    var request = Request(url: url)
    request.client = RequestClient(creationURL: page)
    request.mode = initial.mode
    request.cacheMode = initial.cacheMode
    request.isUnsafeRequest = true
    for (name, value) in initial.headers.sorted(by: { $0.key < $1.key }) {
      request.headerList.append(name: name, value: value)
    }
    return request
  }

  /// The server saw one request per expected entry, each header it recorded as expected.
  /// Upstream's last check, that no expected header is left that the server saw, cannot fail
  /// (every header the server saw was already deleted from the expected ones), so an expected
  /// header the server did not see passes too, as it does upstream.
  private func checkServerState() async throws(CacheTestFailure) {
    let seen = await serverState()
    let expected = expectedState()
    try CacheTestFailure.check(
      false, seen.count == expected.count,
      "assert_equals: expected \(expected.count) but got \(seen.count)")
    for (got, wanted) in zip(seen, expected) {
      for (name, value) in got.sorted(by: { $0.key < $1.key }) where wanted[name] != value {
        throw CacheTestFailure(
          isSetup: false,
          message:
            "assert_equals: \(name) expected \"\(wanted[name] ?? "undefined")\" but got \"\(value)\""
        )
      }
    }
  }

  private func expectedState() -> [[String: String]] {
    var state: [[String: String]] = test.expectedValidationHeaders.map { validates in
      guard validates else { return [:] }
      return validator == .tag
        ? ["If-None-Match": "\"\(identifier)\""] : ["If-Modified-Since": identifier]
    }
    for (index, noCache) in test.expectedNoCacheHeaders.enumerated()
    where noCache && state.indices.contains(index) {
      state[index]["Pragma"] = "no-cache"
      state[index]["Cache-Control"] = "no-cache"
    }
    for (index, maxAge) in (test.expectedMaxAgeHeaders ?? []).enumerated()
    where maxAge && state.indices.contains(index) {
      state[index]["Cache-Control"] = "max-age=0"
    }
    return state
  }
}
