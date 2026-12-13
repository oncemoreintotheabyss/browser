import Foundation
import Testing

/// The conformance ratchet: each upstream test file has a list of the cases expected to fail in
/// `Tests/ExpectedFailures/`, at the file's path in its suite plus `.txt`. A missing list means
/// no expected failures. A failure not on the list fails the run, and so does a listed case
/// that passes, so the lists only shrink.
///
/// Set `MIMESNIFFING_UPDATE_EXPECTED_FAILURES` to rewrite the lists instead of checking them;
/// check that the diff only removes lines.
struct Ratchet {
  static let packageFolder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  static let suites = packageFolder.appending(path: "Suites")
  static let fixtures = packageFolder.appending(path: "Tests/Fixtures")
  static let expectedFailures = packageFolder.appending(path: "Tests/ExpectedFailures")

  static let isUpdating =
    ProcessInfo.processInfo.environment["MIMESNIFFING_UPDATE_EXPECTED_FAILURES"] != nil

  /// The upstream file, relative to `Suites/`: `wpt/mimesniff/mime-types/resources/mime-types.json`.
  let upstreamPath: String

  /// Whether the result goes to the repo's conformance report. Files another package already
  /// reports are checked here without being counted twice.
  var isReported = true

  /// Whether the cases checked are every test the upstream file has, so their count is its
  /// upstream total. A ported file whose tests are counted by hand leaves it false.
  var runsWholeFile = false

  /// How many tests the upstream file has, where they were counted some other way, such as a
  /// ported file's subtests counted by `WPTSubtests`.
  var upstreamTotal: Int?

  var listURL: URL { Self.expectedFailures.appending(path: upstreamPath + ".txt") }

  /// Checks the outcome of every case of the upstream file, in order, and prints the
  /// conformance line.
  func check(_ outcomes: [(name: String, passed: Bool)]) throws {
    let failures = outcomes.filter { !$0.passed }.map(\.name)
    print(
      "CONFORMANCE \(upstreamPath): \(outcomes.count - failures.count)/\(outcomes.count) passing")
    if isReported {
      try reportResult(
        passing: outcomes.count - failures.count,
        total: outcomes.count,
        upstreamTotal: upstreamTotal ?? (runsWholeFile ? outcomes.count : nil)
      )
    }
    if Self.isUpdating {
      try write(failures)
      return
    }
    let expected = read()
    for name in failures where !expected.contains(name) {
      Issue.record("\(upstreamPath): unexpected failure: \(name)")
    }
    let passing = Set(outcomes.filter(\.passed).map(\.name))
    for name in expected.sorted() where passing.contains(name) {
      Issue.record("\(upstreamPath): unexpected pass, remove it from the list: \(name)")
    }
  }

  /// The row for the repo's conformance report, under "Networking" (see the package's
  /// Decisions): "wpt mimesniff" for every file of the MIME Sniffing Standard's directory, and
  /// the suite and folder for any other file.
  private func reportResult(passing: Int, total: Int, upstreamTotal: Int?) throws {
    let components = upstreamPath.split(separator: "/", maxSplits: 1).map(String.init)
    let suite = components[0]
    let path = components[1]
    let folder = path.split(separator: "/").dropLast().joined(separator: "/")
    let spec = WPTNotRunYetTests.directory
    let row = path.hasPrefix(spec + "/") ? spec : folder
    try ConformanceResult(
      name: "\(suite) \(row)",
      area: .networking,
      suite: suite,
      path: path,
      passing: passing,
      total: total,
      upstreamTotal: upstreamTotal,
      expectedFailures: read().count
    ).write()
  }

  private func read() -> Set<String> {
    guard let text = try? String(contentsOf: listURL, encoding: .utf8) else { return [] }
    return Set(text.split(separator: "\n").map(String.init))
  }

  private func write(_ failures: [String]) throws {
    if failures.isEmpty {
      try? FileManager.default.removeItem(at: listURL)
      return
    }
    try FileManager.default.createDirectory(
      at: listURL.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    try (failures.joined(separator: "\n") + "\n").write(
      to: listURL, atomically: true, encoding: .utf8)
  }
}
