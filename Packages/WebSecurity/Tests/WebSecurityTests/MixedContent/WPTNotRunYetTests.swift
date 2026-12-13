import Foundation
import Testing
import WPTSubtests

/// The test files of web-platform-tests' directories for the specs this package implements
/// that no ratchet here runs, reported as not run with their subtests counted, so each row
/// measures its whole suite: every file less the ones `PortedFiles` reports and the generated
/// files `SecurityFeaturesConformanceTests` and `CSPGeneratedConformanceTests` run.
@Suite struct WPTNotRunYetTests {
  static let directories = [
    "content-security-policy",
    "document-policy",
    "hsts",
    "https-upgrades",
    "mixed-content",
    "permissions-policy",
    "sanitizer-api",
    "secure-contexts",
    "trusted-types",
    "upgrade-insecure-requests",
    "x-frame-options",
  ]

  static let suiteFolder = Suite.url("wpt")

  /// The test files, one argument each, so that they are counted in parallel: counting runs
  /// each file in JavaScriptCore.
  static let files: [String] = {
    let run = PortedFiles.paths
      .union(SecurityFeaturesConformanceTests.paths)
      .union(CSPGeneratedConformanceTests.paths)
    return directories.flatMap { directory in
      let files = try? WPTTestDirectory(path: directory, suiteFolder: suiteFolder).testFiles()
      return (files ?? []).map(\.path).filter { !run.contains($0) }
    }
  }()

  @Test func findsTheTestFiles() {
    #expect(Self.files.count > 100)
  }

  @Test func everyPortedFileIsUpstream() {
    let missing = PortedFiles.paths.filter { path in
      !FileManager.default.fileExists(atPath: Self.suiteFolder.appending(path: path).path())
    }

    #expect(PortedFiles.paths.count >= 30)
    #expect(missing.sorted() == [])
  }

  /// A file the counter finds no subtest in still holds one test; a count that is only a lower
  /// bound still keeps the row from being complete.
  @Test(arguments: files)
  func reportsAFileNotRunYet(path: String) throws {
    let file = WPTTestFile(path: path, suiteFolder: Self.suiteFolder)
    let count = try WPTSubtestCounter().count(file)
    let directory = path.split(separator: "/").first.map(String.init) ?? path
    try ConformanceResult(
      name: "wpt \(directory)",
      area: .networking,
      suite: "wpt",
      path: path,
      passing: 0,
      total: 0,
      upstreamTotal: max(1, count.count),
      expectedFailures: 0
    ).write()
  }
}
