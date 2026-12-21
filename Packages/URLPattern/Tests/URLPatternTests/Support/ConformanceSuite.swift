import Foundation

/// Locates the web-platform-tests URL Pattern files that `script/bootstrap`
/// fetches into `Suites/wpt`.
enum ConformanceSuite {
  /// The package root, found relative to this source file.
  static let packageDirectory = URL(filePath: #filePath)
    .deletingLastPathComponent()  // Support
    .deletingLastPathComponent()  // URLPatternTests
    .deletingLastPathComponent()  // Tests
    .deletingLastPathComponent()  // URLPattern
}
