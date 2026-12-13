import Foundation

/// Locates and loads the web-platform-tests URL resources that
/// `script/bootstrap` fetches into `Suites/wpt`.
enum ConformanceSuite {
  /// The package root, found relative to this source file.
  static let packageDirectory = URL(filePath: #filePath)
    .deletingLastPathComponent()  // Support
    .deletingLastPathComponent()  // WebURLTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // WebURL

  static let resourcesDirectory =
    packageDirectory
    .appending(path: "Suites/wpt/url/resources", directoryHint: .isDirectory)

  static let urlPatternResourcesDirectory =
    packageDirectory
    .appending(path: "Suites/wpt/urlpattern/resources", directoryHint: .isDirectory)

  /// Parses one upstream JSON resource, for example `urltestdata.json`.
  static func json(named name: String, in directory: URL = resourcesDirectory) throws -> Any {
    let file = directory.appending(path: name, directoryHint: .notDirectory)
    let bytes = Array(try Data(contentsOf: file))
    // Lone surrogates become U+FFFD, as they do when JavaScript hands the
    // string to `new URL()`.
    let scalarValueBytes = LoneSurrogateReplacer().replacingLoneSurrogates(in: bytes)
    return try JSONSerialization.jsonObject(with: Data(scalarValueBytes))
  }

  /// The test cases of `urltestdata.json`, or of another file in the same
  /// format. The upstream file interleaves comment strings with the case
  /// objects; the comments are dropped.
  static func urlTestCases(named name: String = "urltestdata.json") throws -> [URLTestCase] {
    let entries = try json(named: name) as? [Any] ?? []
    return entries.compactMap { entry in
      guard let fields = entry as? [String: Any] else { return nil }
      return URLTestCase(fields: fields)
    }
  }

  /// The test cases of `toascii.json`, or of another file in the same format.
  static func domainTestCases(named name: String) throws -> [DomainTestCase] {
    let entries = try json(named: name) as? [Any] ?? []
    return entries.compactMap { entry in
      guard let fields = entry as? [String: Any] else { return nil }
      return DomainTestCase(fields: fields)
    }
  }
}

/// One case from `toascii.json` or `IdnaTestV2.json`: a domain, and its ASCII
/// form or nil when it must be rejected.
struct DomainTestCase {
  var input: String
  var output: String?

  init?(fields: [String: Any]) {
    guard let input = fields["input"] as? String else { return nil }
    self.input = input
    output = fields["output"] as? String
  }
}

/// One case from `urltestdata.json`: an input, an optional base, and either
/// a failure or the expected components.
struct URLTestCase {
  var input: String
  var base: String?
  var isFailure: Bool
  var expected: [String: String]

  init?(fields: [String: Any]) {
    guard let input = fields["input"] as? String else { return nil }
    self.input = input
    base = fields["base"] as? String
    isFailure = fields["failure"] as? Bool ?? false
    expected = fields.compactMapValues { $0 as? String }
  }
}
