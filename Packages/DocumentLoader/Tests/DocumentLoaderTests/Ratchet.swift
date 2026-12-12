import Foundation
import Testing

/// The conformance ratchet: each upstream test file has a list of the cases expected to fail in
/// `Tests/ExpectedFailures/`, at the file's path in its suite plus `.txt`. A missing list means
/// no expected failures. A failure not on the list fails the run, and so does a listed case
/// that passes, so the lists only shrink.
///
/// Set `DOCUMENTLOADER_UPDATE_EXPECTED_FAILURES` to rewrite the lists instead of checking them;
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
    ProcessInfo.processInfo.environment["DOCUMENTLOADER_UPDATE_EXPECTED_FAILURES"] != nil

  /// The upstream file, relative to `Suites/`: `html5lib-tests/encoding/tests1.dat`.
  let upstreamPath: String

  /// Whether the cases checked are every test the upstream file has, so their count is its
  /// upstream total. A ported file whose tests are counted by hand leaves it false.
  var runsWholeFile = false

  /// The report's row and area, where they are another package's: nil for the row of the
  /// file's suite and folder under "URL and encoding".
  var row: (name: String, area: ConformanceResult.Area)?

  var listURL: URL { Self.expectedFailures.appending(path: upstreamPath + ".txt") }

  /// Checks the outcome of every case of the upstream file, in order, and prints the
  /// conformance line.
  func check(_ outcomes: [(name: String, passed: Bool)]) throws {
    let failures = outcomes.filter { !$0.passed }.map(\.name)
    print(
      "CONFORMANCE \(upstreamPath): \(outcomes.count - failures.count)/\(outcomes.count) passing")
    try reportResult(
      passing: outcomes.count - failures.count,
      total: outcomes.count,
      upstreamTotal: runsWholeFile ? outcomes.count : try countedUpstreamTotal(at: outcomes.count)
    )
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

  /// The subtests of a web-platform-tests file ported by hand, counted by `WPTSubtests`, and at
  /// least as many as were ported; nil for another suite's file.
  private func countedUpstreamTotal(at least: Int) throws -> Int? {
    guard upstreamPath.hasPrefix("wpt/") else { return nil }
    let path = String(upstreamPath.dropFirst("wpt/".count))
    #expect(WPTNotRunYetTests.filesRun.contains(path))
    return max(least, try WPTNotRunYetTests.upstreamTotal(of: path))
  }

  /// Reports an upstream file that is not run yet, so its tests still count toward the total.
  func reportNotRunYet(upstreamTotal: Int) throws {
    try reportResult(passing: 0, total: 0, upstreamTotal: upstreamTotal)
  }

  /// The row for the repo's conformance report: the suite and the upstream file's folder, such
  /// as "wpt html/syntax/charset", under "URL and encoding" (see the package's Decisions).
  private func reportResult(passing: Int, total: Int, upstreamTotal: Int? = nil) throws {
    let components = upstreamPath.split(separator: "/", maxSplits: 1).map(String.init)
    let suite = components[0]
    let path = components[1]
    let folder = path.split(separator: "/").dropLast().joined(separator: "/")
    try ConformanceResult(
      name: row?.name ?? "\(suite) \(folder)",
      area: row?.area ?? .urlAndEncoding,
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
