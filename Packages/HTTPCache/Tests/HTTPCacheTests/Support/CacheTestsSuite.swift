import Foundation

/// http-tests/cache-tests as data: `Tests/Fixtures/cache-tests/tests.json`, the suite's own
/// JSON export at the pinned commit (`script/export-cache-tests`). A suite file holds tests;
/// a test is a list of requests, each saying what the server sends and what to expect.
struct CacheTestsSuite: Decodable, Sendable {
  var id: String
  var name: String
  var tests: [CacheTest]

  static let fixture = Fixtures.root.appending(path: "cache-tests/tests.json")

  static func load() throws -> [CacheTestsSuite] {
    try JSONDecoder().decode([CacheTestsSuite].self, from: Data(contentsOf: fixture))
  }
}

struct CacheTest: Decodable, Sendable {
  var id: String
  var name: String
  var requests: [CacheTestRequest]
  var browserSkip: Bool?
  var cdnOnly: Bool?

  enum CodingKeys: String, CodingKey {
    case id, name, requests
    case browserSkip = "browser_skip"
    case cdnOnly = "cdn_only"
  }

  /// Whether a browser's cache runs it: not `browser_skip`, not `cdn_only`.
  var isForBrowsers: Bool { browserSkip != true && cdnOnly != true }
}

/// One request of a test: the members of its object, read by name.
struct CacheTestRequest: Codable, Sendable {
  var members: [String: JSONValue]

  init(from decoder: any Decoder) throws {
    members = try decoder.singleValueContainer().decode([String: JSONValue].self)
  }

  func encode(to encoder: any Encoder) throws {
    var container = encoder.singleValueContainer()
    try container.encode(members)
  }

  subscript(_ name: String) -> JSONValue? { members[name] }

  func has(_ name: String) -> Bool { members[name] != nil }

  func flag(_ name: String) -> Bool { members[name]?.bool == true }

  /// A list of header fields: `[name, value]`, with an optional third member.
  func headers(_ name: String) -> [[JSONValue]] {
    (members[name]?.array ?? []).compactMap(\.array)
  }

  var method: String { members["request_method"]?.string ?? "GET" }

  /// `client/utils.mjs`'s `setupCheck`: whether a failed check of `member` means the test
  /// could not be set up rather than that the cache failed it.
  func isSetup(_ member: String) -> Bool {
    if flag("setup") { return true }
    return (members["setup_tests"]?.array ?? []).contains { $0.string == member }
  }
}
