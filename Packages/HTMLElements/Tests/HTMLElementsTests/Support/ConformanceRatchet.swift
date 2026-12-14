import ConformanceRunner
import Foundation
import Testing

/// Holds one upstream test file to its list of expected failures, through
/// ConformanceRunner's `Ratchet`.
///
/// The list lives in `Tests/ExpectedFailures/wpt/url/<upstream file>.txt`,
/// one subtest name per line, sorted. To rewrite the lists from the current
/// results, run the tests with `CONFORMANCE_RATCHET=record`.
struct ConformanceRatchet {
  /// The outcome of one upstream subtest.
  struct Result {
    var name: String
    var passed: Bool
  }

  /// The upstream test file in web-platform-tests' `url` folder, for
  /// example `a-element.html`.
  var upstreamFile: String

  private var ratchet: Ratchet {
    Ratchet(
      row: ReportRow(
        name: "wpt url a and area", area: .url, suite: "wpt",
        path: "url/\(upstreamFile)", spec: "url"),
      folders: PackageFolders(package: URLDataFiles.packageDirectory)
    )
  }

  /// Checks `results` against the expected failures and reports them.
  func verify(_ results: [Result], sourceLocation: SourceLocation = #_sourceLocation) throws {
    let cases = results.map { result in
      CaseResult(
        id: result.name,
        outcome: result.passed ? .pass : .fail(expected: "pass", actual: "fail"))
    }
    try ratchet.check(cases, sourceLocation: sourceLocation)
  }

  /// Makes a subtest name fit on one line of an expected-failures file:
  /// everything outside printable ASCII, and the backslash, is written as a
  /// `\u{...}` escape.
  static func escaped(_ name: String) -> String {
    CaseID.oneLine(name)
  }
}
