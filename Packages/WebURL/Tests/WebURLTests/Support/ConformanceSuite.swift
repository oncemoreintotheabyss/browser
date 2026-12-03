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

  /// Parses one upstream JSON resource, for example `urltestdata.json`.
  static func json(named name: String) throws -> Any {
    let file = resourcesDirectory.appending(path: name, directoryHint: .notDirectory)
    let data = try Data(contentsOf: file)
    return try JSONSerialization.jsonObject(with: data)
  }

  /// The test cases of `urltestdata.json`. The upstream file interleaves
  /// comment strings with the case objects; the comments are dropped.
  static func urlTestCases() throws -> [URLTestCase] {
    let entries = try json(named: "urltestdata.json") as? [Any] ?? []
    return entries.compactMap { entry in
      guard let fields = entry as? [String: Any] else { return nil }
      return URLTestCase(fields: fields)
    }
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
