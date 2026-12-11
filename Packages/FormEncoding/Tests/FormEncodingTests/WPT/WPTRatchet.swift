import Foundation
import Testing

/// Holds one ported upstream test file to its list of expected failures.
///
/// The list lives in `Tests/ExpectedFailures/<upstream file>.txt`, one
/// subtest name per line, sorted; a missing file means none. A subtest that
/// fails without being listed is an error, and so is a listed one that
/// passes: the list can only shrink.
///
/// To rewrite the lists from the current results, run the tests with the
/// environment variable `FORMENCODING_RECORD_EXPECTED_FAILURES=1`.
struct WPTRatchet {
  /// The package's `Tests` folder.
  static let testsFolder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  /// The web-platform-tests checkout `script/bootstrap` links.
  static let suiteFolder = testsFolder.deletingLastPathComponent()
    .appending(path: "Suites/wpt", directoryHint: .isDirectory)

  var file: WPTFile

  private var expectedFailuresFile: URL {
    Self.testsFolder.appending(
      path: "ExpectedFailures/\(file.name).txt", directoryHint: .notDirectory)
  }

  func verify(sourceLocation: SourceLocation = #_sourceLocation) throws {
    let results = file.subtests.map { (name: $0.name, passed: $0.passes()) }
    let failures = Set(results.filter { !$0.passed }.map(\.name))
    let passes = Set(results.filter(\.passed).map(\.name))
    let expectedFailures = try loadExpectedFailures()
    print("\(file.name): \(passes.count) of \(results.count) ported subtests pass")
    try ConformanceResult(
      name: "wpt url URLSearchParams",
      area: .urlAndEncoding,
      suite: "wpt",
      path: "url/\(file.name)",
      passing: passes.count,
      total: results.count,
      upstreamTotal: file.upstreamTotal,
      expectedFailures: expectedFailures.count
    ).write()

    if ProcessInfo.processInfo.environment["FORMENCODING_RECORD_EXPECTED_FAILURES"] == "1" {
      try record(failures)
      return
    }
    for name in failures.subtracting(expectedFailures).sorted() {
      Issue.record("Unexpected failure in \(file.name): \(name)", sourceLocation: sourceLocation)
    }
    for name in expectedFailures.subtracting(failures).sorted() {
      Issue.record(
        "Unexpected pass or unknown name in \(file.name), remove it from the expected failures: \(name)",
        sourceLocation: sourceLocation
      )
    }
  }

  private func loadExpectedFailures() throws -> Set<String> {
    let path = expectedFailuresFile.path(percentEncoded: false)
    guard FileManager.default.fileExists(atPath: path) else { return [] }
    let text = try String(contentsOf: expectedFailuresFile, encoding: .utf8)
    return Set(text.split(separator: "\n").map(String.init))
  }

  private func record(_ failures: Set<String>) throws {
    guard !failures.isEmpty else {
      try? FileManager.default.removeItem(at: expectedFailuresFile)
      return
    }
    try FileManager.default.createDirectory(
      at: expectedFailuresFile.deletingLastPathComponent(), withIntermediateDirectories: true)
    let text = failures.sorted().map { $0 + "\n" }.joined()
    try text.write(to: expectedFailuresFile, atomically: true, encoding: .utf8)
  }
}
