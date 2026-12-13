import ConformanceRunner
import Foundation
import Testing

/// One case of an upstream test file and whether it passed. It shadows ConformanceRunner's
/// `Outcome` in this target; `CaseResult` turns it into one.
struct Outcome {
  var name: String
  var passed: Bool

  var result: CaseResult {
    CaseResult(
      id: name,
      outcome: passed ? .pass : .fail(expected: "what upstream asserts", actual: "something else"))
  }
}

/// The conformance ratchet, on ConformanceRunner, whose `Ratchet` this shadows in this target:
/// each upstream test file has a list of the cases expected to fail in `Tests/ExpectedFailures/`,
/// at its path in `Suites/` plus `.txt`. A missing list means no expected failures. A failure not
/// on the list fails the run, and so does a listed case that passes, so the lists only shrink.
///
/// `CONFORMANCE_RATCHET=tighten` drops the cases that pass from the lists, and
/// `CONFORMANCE_RATCHET=record` rewrites them; check that the diff only removes lines.
struct Ratchet {
  static let folders = PackageFolders(package: Suite.package)

  /// The row of the repo's conformance report, such as `structured-field-tests`.
  let name: String

  /// The suite's folder in `Suites/`, such as `structured-field-tests`.
  let suite: String

  /// The upstream file inside the suite, such as `list.json`. Every case of it is run.
  let path: String

  /// Checks every case's outcome and reports the counts.
  func check(_ outcomes: [Outcome], sourceLocation: SourceLocation = #_sourceLocation) throws {
    try check(outcomes.map(\.result), sourceLocation: sourceLocation)
  }

  /// Checks cases already made, such as a hand-ported file's padded ones.
  func check(_ results: [CaseResult], sourceLocation: SourceLocation = #_sourceLocation) throws {
    let row = ReportRow(name: name, area: .networking, suite: suite, path: path)
    try ConformanceRunner.Ratchet(row: row, folders: Self.folders)
      .check(results, sourceLocation: sourceLocation)
  }
}
