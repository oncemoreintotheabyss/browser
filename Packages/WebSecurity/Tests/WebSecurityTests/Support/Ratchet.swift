import Foundation
import Testing

/// One case of an upstream test file and whether it passed.
struct Outcome {
  var name: String
  var passed: Bool
}

/// The conformance ratchet: each upstream test file has a list of the cases expected to fail in
/// `Tests/ExpectedFailures/`, at its path in `Suites/` plus `.txt`. A missing list means no
/// expected failures. A failure not on the list fails the run, and so does a listed case that
/// passes, so the lists only shrink.
///
/// Set `WEBSECURITY_UPDATE_EXPECTED_FAILURES=1` to rewrite the lists instead of checking them,
/// then check that the diff only removes lines.
struct Ratchet {
  static let isUpdating =
    ProcessInfo.processInfo.environment["WEBSECURITY_UPDATE_EXPECTED_FAILURES"] == "1"

  /// The row of the repo's conformance report, or nil for cases ported from an upstream file
  /// rather than read from it, which are not reported.
  let name: String?

  /// The suite's folder in `Suites/`, such as `structured-field-tests`.
  let suite: String

  /// The upstream file inside the suite, such as `list.json`.
  let path: String

  /// Whether every case of the upstream file is run, so the report can count the file as the
  /// whole of its upstream tests. False for a file whose cases are only part of a spec's tests.
  var runsWholeFile = false

  private var listURL: URL {
    Suite.package.appending(path: "Tests/ExpectedFailures/\(suite)/\(path).txt")
  }

  /// Checks every case's outcome and reports the counts.
  func check(_ outcomes: [Outcome], sourceLocation: SourceLocation = #_sourceLocation) throws {
    let failures = Set(outcomes.filter { !$0.passed }.map(\.name))
    let passes = Set(outcomes.filter(\.passed).map(\.name))
    let expected = read()
    let passing = outcomes.count { $0.passed }
    print("CONFORMANCE \(suite)/\(path): \(passing) of \(outcomes.count) passing")
    if let name {
      try ConformanceResult(
        name: name,
        area: .networking,
        suite: suite,
        path: path,
        passing: passing,
        total: outcomes.count,
        upstreamTotal: runsWholeFile ? outcomes.count : nil,
        expectedFailures: expected.count
      ).write()
    }

    if Self.isUpdating {
      try write(failures)
      return
    }
    for name in failures.subtracting(expected).sorted() {
      Issue.record("\(suite)/\(path): unexpected failure: \(name)", sourceLocation: sourceLocation)
    }
    for name in expected.intersection(passes).sorted() {
      Issue.record(
        "\(suite)/\(path): unexpected pass, remove it from the list: \(name)",
        sourceLocation: sourceLocation
      )
    }
  }

  private func read() -> Set<String> {
    guard let text = try? String(contentsOf: listURL, encoding: .utf8) else { return [] }

    return Set(text.split(separator: "\n").map(String.init))
  }

  private func write(_ failures: Set<String>) throws {
    guard !failures.isEmpty else {
      try? FileManager.default.removeItem(at: listURL)
      return
    }
    try FileManager.default.createDirectory(
      at: listURL.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    let text = failures.sorted().map { $0 + "\n" }.joined()
    try text.write(to: listURL, atomically: true, encoding: .utf8)
  }
}
