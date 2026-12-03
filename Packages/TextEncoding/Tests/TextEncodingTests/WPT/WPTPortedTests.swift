import Foundation
import Testing

/// Runs the web-platform-tests JavaScript tests that were ported by hand into
/// `Tests/Fixtures/WPT/`, one JSON file per upstream test file.
@Suite struct WPTPortedTests {
  /// Every fixture under `Tests/Fixtures/WPT`, as a path relative to `Tests/Fixtures`.
  static let fixturePaths: [String] = {
    let folder = Fixtures.root.appending(path: "WPT")
    let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)
    let urls = files?.compactMap { $0 as? URL } ?? []
    let prefix = Fixtures.root.path + "/"
    return
      urls
      .filter { $0.pathExtension == "json" }
      .map { String($0.path.dropFirst(prefix.count)) }
      .sorted()
  }()

  @Test func thereAreFixtures() {
    #expect(!Self.fixturePaths.isEmpty)
  }

  @Test(arguments: fixturePaths)
  func ported(path: String) throws {
    let fixture = try DecodingFixture(path: path)
    let upstream = try #require(fixture.upstream)
    #expect(path == "WPT/\(upstream).json")
    try ConformanceRatchet(upstream: upstream).check(fixture.run())
  }
}
