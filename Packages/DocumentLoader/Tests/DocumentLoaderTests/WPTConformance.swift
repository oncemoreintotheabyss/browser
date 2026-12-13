import ConformanceRunner
import Foundation
import Testing
import WPTSubtests

/// The package's conformance ratchets, on ConformanceRunner: each upstream file is held to its
/// list of expected failures in `Tests/ExpectedFailures/`, at its path in its suite plus
/// `.txt`, and reported in the row of its suite and folder under "URL and encoding" (see the
/// package's Decisions), unless it says otherwise.
enum WPTConformance {
  static let folders = PackageFolders(containing: #filePath)

  static let suiteFolder = folders.suites.appending(path: "wpt")

  static let fixtures = folders.expectedFailures.deletingLastPathComponent()
    .appending(path: "Fixtures")

  /// The row of a file, by its path in its suite: "wpt html/syntax/charset".
  static func row(
    suite: String = "wpt", _ path: String, name: String? = nil,
    area: ReportRow.Area = .urlAndEncoding
  ) -> ReportRow {
    let folder = path.split(separator: "/").dropLast().joined(separator: "/")
    return ReportRow(name: name ?? "\(suite) \(folder)", area: area, suite: suite, path: path)
  }

  /// Checks and reports a web-platform-tests file ported by hand. Each upstream subtest, found
  /// by name, has the outcome of the ported case of the same name, and a subtest not ported is
  /// skipped for `reason`; a ported case upstream has no subtest for fails the test. A file in
  /// which `WPTSubtests` finds no named subtest (a reftest, a page that registers its tests
  /// once its frames load, or one test named by the page's title) is its ported cases.
  static func checkPorted(
    _ path: String,
    outcomes: [(name: String, outcome: Outcome)],
    row: ReportRow? = nil,
    sourceLocation: SourceLocation = #_sourceLocation,
    notPorted reason: SkipReason = .needsScripting
  ) throws {
    let ported = numbered(outcomes)
    let file = WPTTestFile(path: path, suiteFolder: suiteFolder)
    let upstream = try WPTSubtestCases(file: file).cases().map(\.id)
    let ratchet = Ratchet(row: row ?? Self.row(path), folders: folders)
    // One test with no name is named by the page's title, which WPTSubtests does not read.
    if upstream == [CaseID.oneLine(path)] || upstream == [""] {
      let results = ported.map { CaseResult(id: $0.id, outcome: $0.outcome) }
      try ratchet.check(results, sourceLocation: sourceLocation)
      return
    }
    let outcomes = Dictionary(ported.map { ($0.id, $0.outcome) }) { first, _ in first }
    let results = upstream.map { id in CaseResult(id: id, outcome: outcomes[id] ?? .skip(reason)) }
    try ratchet.check(results, sourceLocation: sourceLocation)
    for (id, _) in ported where !upstream.contains(id) {
      Issue.record("\(path): no upstream subtest is named \(id)", sourceLocation: sourceLocation)
    }
  }

  /// The outcomes in order, named by ID, a repeated name numbered as `WPTSubtestCases`
  /// numbers it.
  private static func numbered(_ outcomes: [(name: String, outcome: Outcome)]) -> [(
    id: String, outcome: Outcome
  )] {
    var seen: [String: Int] = [:]
    return outcomes.map { name, outcome in
      let id = CaseID.oneLine(name)
      seen[id, default: 0] += 1
      let count = seen[id, default: 1]
      return (id: count == 1 ? id : "\(id) (\(count))", outcome: outcome)
    }
  }

  /// A pass, or a failure that says what upstream expects.
  static func outcome(_ passed: Bool, expected: String = "what upstream asserts") -> Outcome {
    passed ? .pass : .fail(expected: expected, actual: "something else")
  }
}
