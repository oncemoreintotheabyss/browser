import ConformanceRunner
import Foundation
import Testing

/// The outcome of one conformance case.
struct ConformanceCaseResult {
  let name: String
  /// What went wrong, or `nil` when the case passed.
  let failure: String?
}

/// Holds the results for one upstream test file against that file's list of expected failures,
/// with ConformanceRunner's ratchet, in the "wpt encoding" row.
///
/// The list is `Tests/ExpectedFailures/wpt/<upstream path>.txt`, one case name per line; no
/// file means no expected failures. A failure that is not listed is an issue, and so is a listed
/// case that passes or no longer exists, so a list can only shrink.
struct ConformanceRatchet {
  /// The upstream test file, relative to the suite's root, for example
  /// "encoding/textdecoder-fatal.any.js".
  let upstream: String

  static func row(_ path: String) -> ReportRow {
    ReportRow(name: "wpt encoding", area: .encoding, suite: "wpt", path: path, spec: "encoding")
  }

  func check(_ results: [ConformanceCaseResult], sourceLocation: SourceLocation = #_sourceLocation)
    throws
  {
    #expect(
      WPTFilesRun.paths.contains(upstream),
      "\(upstream) is run: list it in WPTFilesRun, so it is not reported as not run yet")
    let outcomes = results.map { result in
      CaseResult(
        id: result.name,
        outcome: result.failure.map { .fail(expected: "a pass", actual: $0) } ?? .pass)
    }
    try Ratchet(row: Self.row(upstream)).check(outcomes, sourceLocation: sourceLocation)
  }
}
