import Foundation

/// One of web-platform-tests' `fetch/api/request/request-cache-*.any.js` files as data:
/// `Tests/Fixtures/wpt-request-cache/<name>.json`, the tests the file passes to `run_tests()`
/// at the pinned commit (`script/export-wpt-http-cache`), with `now` the test clock's start.
struct WPTRequestCacheFile: Sendable {
  static let folder = Fixtures.root.appending(path: "wpt-request-cache")

  /// The upstream file's name: `request-cache-default.any.js`.
  var name: String
  var tests: [WPTRequestCacheTest]

  /// The page a browser runs the file in, which its requests are relative to.
  var page: String {
    "http://web-platform.test:8000/fetch/api/request/" + name.replacing(".js", with: ".html")
  }

  static func load() throws -> [WPTRequestCacheFile] {
    let names = try FileManager.default.contentsOfDirectory(atPath: folder.path())
      .filter { $0.hasSuffix(".any.json") }
      .sorted()
    return try names.map { name in
      let data = try Data(contentsOf: folder.appending(path: name))
      return WPTRequestCacheFile(
        name: name.replacing(".json", with: ".js"),
        tests: try JSONDecoder().decode([WPTRequestCacheTest].self, from: data))
    }
  }
}

/// A test as `request-cache.js` describes its keys: each runs twice, with an `ETag` and with
/// a `Last-Modified`.
struct WPTRequestCacheTest: Decodable, Sendable {
  var name: String
  /// `fresh` or `stale`: whether the response's `Expires` is a year ahead or a year ago.
  var state: String
  var requestCache: [String]
  var requestHeaders: [[String: String]]?
  /// `error` where the fetch is expected to reject.
  var response: [String?]?
  var expectedValidationHeaders: [Bool]
  var expectedNoCacheHeaders: [Bool]
  var expectedMaxAgeHeaders: [Bool]?
  var vary: String?
  var cacheControl: String?
  /// `same-origin` or `cross-origin`: the server redirects to the script there.
  var redirect: String?

  enum CodingKeys: String, CodingKey {
    case name, state, response, vary, redirect
    case requestCache = "request_cache"
    case requestHeaders = "request_headers"
    case expectedValidationHeaders = "expected_validation_headers"
    case expectedNoCacheHeaders = "expected_no_cache_headers"
    case expectedMaxAgeHeaders = "expected_max_age_headers"
    case cacheControl = "cache_control"
  }
}
