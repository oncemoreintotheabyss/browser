import Foundation

/// Locates and loads the web-platform-tests URL data files that
/// `script/bootstrap` fetches into `Suites/wpt`.
enum URLDataFiles {
  /// The package root, found relative to this source file.
  static let packageDirectory = URL(filePath: #filePath)
    .deletingLastPathComponent()  // Support
    .deletingLastPathComponent()  // HTMLElementsTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // HTMLElements

  static let resourcesDirectory =
    packageDirectory
    .appending(path: "Suites/wpt/url/resources", directoryHint: .isDirectory)

  /// Parses one upstream JSON resource, for example `urltestdata.json`.
  static func json(named name: String) throws -> Any {
    let file = resourcesDirectory.appending(path: name, directoryHint: .notDirectory)
    let bytes = Array(try Data(contentsOf: file))
    // Lone surrogates become U+FFFD, as they do when the URL parser reads
    // the attribute's string.
    let scalarValueBytes = LoneSurrogateReplacer().replacingLoneSurrogates(in: bytes)
    return try JSONSerialization.jsonObject(with: Data(scalarValueBytes))
  }

  /// The cases of `urltestdata.json` and `urltestdata-javascript-only.json`,
  /// in that order, as `a-element.js` and `a-element-origin.js` load them.
  /// Comment strings are dropped.
  static func urlTestCases() throws -> [[String: Any]] {
    let names = ["urltestdata.json", "urltestdata-javascript-only.json"]
    return try names.flatMap { name in
      (try json(named: name) as? [Any] ?? []).compactMap { $0 as? [String: Any] }
    }
  }
}
