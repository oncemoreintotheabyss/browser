import Foundation

/// One of web-platform-tests' `fetch/http-cache/*.any.js` files as data:
/// `Tests/Fixtures/wpt-http-cache/<name>.json`, the tests the file passes to `run_tests()` at
/// the pinned commit (`script/export-wpt-http-cache`). A test is a list of requests, each
/// saying what the server sends and what to expect, as in cache-tests.
struct WPTHTTPCacheFile: Sendable {
  static let folder = Fixtures.root.appending(path: "wpt-http-cache")

  /// The upstream file's name: `status.any.js`.
  var name: String
  var tests: [WPTHTTPCacheTest]

  /// The page a browser runs the file in, which its requests are relative to.
  var page: String {
    "https://web-platform.test:8443/fetch/http-cache/" + name.replacing(".js", with: ".html")
  }

  static func load() throws -> [WPTHTTPCacheFile] {
    let names = try FileManager.default.contentsOfDirectory(atPath: folder.path())
      .filter { $0.hasSuffix(".any.json") }
      .sorted()
    return try names.map { name in
      let data = try Data(contentsOf: folder.appending(path: name))
      return WPTHTTPCacheFile(
        name: name.replacing(".json", with: ".js"),
        tests: try JSONDecoder().decode([WPTHTTPCacheTest].self, from: data))
    }
  }
}

struct WPTHTTPCacheTest: Decodable, Sendable {
  var name: String
  var requests: [CacheTestRequest]
  /// Whether the server must have seen exactly as many requests as the test lists.
  var checkCount: Bool?

  enum CodingKeys: String, CodingKey {
    case name, requests
    case checkCount = "check_count"
  }
}
