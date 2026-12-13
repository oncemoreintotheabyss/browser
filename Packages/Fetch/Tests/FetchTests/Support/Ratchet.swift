import Foundation
import Testing

/// The conformance ratchet: each upstream test file has a list of the cases expected to fail in
/// `Tests/ExpectedFailures/`, at the file's path in its suite plus `.txt`. A missing list means
/// no expected failures. A failure not on the list fails the run, and so does a listed case
/// that passes, so the lists only shrink.
///
/// Set `FETCH_UPDATE_EXPECTED_FAILURES` to rewrite the lists instead of checking them; check
/// that the diff only removes lines.
struct Ratchet {
  static let expectedFailures = Fixtures.package.appending(path: "Tests/ExpectedFailures")

  static let isUpdating =
    ProcessInfo.processInfo.environment["FETCH_UPDATE_EXPECTED_FAILURES"] != nil

  /// The upstream file, relative to `Suites/`: `wpt/fetch/data-urls/resources/data-urls.json`.
  let upstreamPath: String

  /// Whether the result goes to the repo's conformance report. Files another package already
  /// reports are checked here without being counted twice.
  var isReported = true

  /// The tests upstream has for what is run here, when not the whole file's: part of a file
  /// another package reports.
  var upstreamTotal: Int?

  var listURL: URL { Self.expectedFailures.appending(path: upstreamPath + ".txt") }

  /// Checks the outcome of every case of the upstream file, in order, and prints the
  /// conformance line.
  func check(_ outcomes: [(name: String, passed: Bool)]) throws {
    let failures = outcomes.filter { !$0.passed }.map(\.name)
    print(
      "CONFORMANCE \(upstreamPath): \(outcomes.count - failures.count)/\(outcomes.count) passing")
    let expected = read()
    if isReported {
      try reportResult(
        passing: outcomes.count - failures.count, total: outcomes.count, expected: expected)
    }
    if Self.isUpdating {
      try write(failures)
      return
    }
    for name in failures where !expected.contains(name) {
      Issue.record("\(upstreamPath): unexpected failure: \(name)")
    }
    let passing = Set(outcomes.filter(\.passed).map(\.name))
    for name in expected.sorted() where passing.contains(name) {
      Issue.record("\(upstreamPath): unexpected pass, remove it from the list: \(name)")
    }
  }

  /// The row for the repo's conformance report: "wpt fetch" or "wpt referrer-policy",
  /// under "Networking".
  private func reportResult(passing: Int, total: Int, expected: Set<String>) throws {
    let components = upstreamPath.split(separator: "/", maxSplits: 1).map(String.init)
    let path = components.count > 1 ? components[1] : upstreamPath
    let directory = path.split(separator: "/").first.map(String.init) ?? path
    try ConformanceResult(
      name: "\(components[0]) \(directory)",
      area: .networking,
      suite: components[0],
      path: path,
      passing: passing,
      total: total,
      upstreamTotal: try upstreamTotal(of: path, total: total),
      expectedFailures: expected.count
    ).write()
  }

  /// The tests upstream has in the file: a data file's cases are all of them; a test file
  /// ported by hand has its subtests counted by `WPTSubtests`, and must be listed as run.
  private func upstreamTotal(of path: String, total: Int) throws -> Int {
    if let upstreamTotal { return upstreamTotal }
    guard !path.hasSuffix(".json") else { return total }
    #expect(WPTNotRunYetTests.filesRun.contains(path))
    return max(total, try WPTNotRunYetTests.upstreamTotal(of: path))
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

  /// One line per case: control characters and non-ASCII written as `\u{…}`.
  static func escaped(_ text: String) -> String {
    text.unicodeScalars.map { scalar in
      (0x20...0x7E).contains(scalar.value)
        ? String(scalar) : "\\u{\(String(scalar.value, radix: 16, uppercase: true))}"
    }.joined()
  }
}
