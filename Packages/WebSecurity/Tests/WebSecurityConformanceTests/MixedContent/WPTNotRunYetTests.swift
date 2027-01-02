import ConformanceRunner
import Foundation
import Testing
import WPTSubtests

/// The test files of web-platform-tests' directories for the specs this package implements
/// that no ratchet here runs, reported as skipped subtest by subtest, so each row
/// measures its whole suite: every file less the ones `PortedFiles` reports and the generated
/// files `SecurityFeaturesConformanceTests` and `CSPGeneratedConformanceTests` run, and the
/// embedded-enforcement files `EmbeddedEnforcementConformanceTests` runs, and the trusted-types
/// pages `WPTTrustedTypesPageTests` runs, and the sanitizer-api pages `WPTSanitizerPageTests`
/// runs.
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

  /// The folders of web-platform-tests `script/bootstrap` fetches, the only ones `WPTSubtests`
  /// reads scripts from, so the counts do not depend on what other packages fetch into the
  /// shared cache. Keep it the same as the bootstrap's list.
  static let fetchedFolders = [
    "common",
    "content-security-policy",
    "document-policy",
    "hsts",
    "https-upgrades",
    "interfaces",
    "mathml/support",
    "mixed-content",
    "permissions-policy",
    "resources",
    "sanitizer-api",
    "secure-contexts",
    "trusted-types",
    "upgrade-insecure-requests",
    "x-frame-options",
  ]

  /// The test files, one argument each, so that they are counted in parallel: counting runs
  /// each file in JavaScriptCore.
  static let files: [String] = {
    let run = PortedFiles.paths
      .union(SecurityFeaturesConformanceTests.paths)
      .union(CSPGeneratedConformanceTests.paths)
      .union(EmbeddedEnforcementConformanceTests.paths)
      .union(WPTTrustedTypesPageTests.paths)
      .union(WPTSanitizerPageTests.paths)
      .union(WPTCSPPageTests.paths)
      .union(PagesRunInFetch.paths)
    return directories.flatMap { directory in
      let files = try? WPTTestDirectory(
        path: directory, suiteFolder: suiteFolder, fetchedFolders: fetchedFolders
      ).testFiles()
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

  /// Every subtest the counter finds is skipped. A file it finds no subtest in still holds one
  /// test; a count that is only a lower bound still keeps the row from being complete.
  @Test(arguments: files)
  func reportsAFileNotRunYet(path: String) async throws {
    let file = WPTTestFile(
      path: path, suiteFolder: Self.suiteFolder, fetchedFolders: Self.fetchedFolders)
    let directory = path.split(separator: "/").first.map(String.init) ?? path
    let row = ReportRow(
      name: "wpt \(directory)", area: .networking, suite: "wpt", path: path,
      spec: Ratchet.spec(ofDirectory: directory), standing: CaseStanding(webPlatformTestPath: path))
    try await ConformanceRunner.Ratchet(row: row, folders: Ratchet.folders)
      .run(WPTSubtestCases(file: file)) { _ in .skip(.other("not ported")) }
  }
}
