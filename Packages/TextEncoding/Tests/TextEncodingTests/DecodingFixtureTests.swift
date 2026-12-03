import Foundation
import Testing

/// Runs the decoding cases written for this package, in `Tests/Fixtures/Decoding/`.
/// Unlike the conformance suites these have no expected failures: all must pass.
@Suite struct DecodingFixtureTests {
  /// Every fixture in `Tests/Fixtures/Decoding`, as a path relative to `Tests/Fixtures`.
  static let fixturePaths: [String] = {
    let folder = Fixtures.root.appending(path: "Decoding")
    let urls = try? FileManager.default.contentsOfDirectory(
      at: folder, includingPropertiesForKeys: nil)
    return (urls ?? [])
      .filter { $0.pathExtension == "json" }
      .map { "Decoding/\($0.lastPathComponent)" }
      .sorted()
  }()

  @Test func thereAreFixtures() {
    #expect(!Self.fixturePaths.isEmpty)
  }

  @Test(arguments: fixturePaths)
  func decoding(path: String) throws {
    let results = try DecodingFixture(path: path).run()
    #expect(!results.isEmpty)
    for result in results {
      #expect(result.failure == nil, "\(path): \(result.name)")
    }
  }
}
