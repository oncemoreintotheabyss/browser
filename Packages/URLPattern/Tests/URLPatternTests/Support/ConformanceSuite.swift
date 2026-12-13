import Foundation

/// Locates and loads the web-platform-tests URL Pattern resources that
/// `script/bootstrap` fetches into `Suites/wpt`.
enum ConformanceSuite {
  /// The package root, found relative to this source file.
  static let packageDirectory = URL(filePath: #filePath)
    .deletingLastPathComponent()  // Support
    .deletingLastPathComponent()  // URLPatternTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // URLPattern

  static let urlPatternResourcesDirectory =
    packageDirectory
    .appending(path: "Suites/wpt/urlpattern/resources", directoryHint: .isDirectory)

  /// Parses one upstream JSON resource, for example `urlpatterntestdata.json`.
  static func json(named name: String, in directory: URL = urlPatternResourcesDirectory) throws
    -> Any
  {
    let file = directory.appending(path: name, directoryHint: .notDirectory)
    let bytes = Array(try Data(contentsOf: file))
    // Lone surrogates become U+FFFD, as they do when JavaScript hands the
    // string to `new URLPattern()`.
    let scalarValueBytes = LoneSurrogateReplacer().replacingLoneSurrogates(in: bytes)
    return try JSONSerialization.jsonObject(with: Data(scalarValueBytes))
  }
}
