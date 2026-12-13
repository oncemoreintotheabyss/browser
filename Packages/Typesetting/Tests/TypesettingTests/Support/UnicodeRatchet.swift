import ConformanceRunner
import Testing

/// Holds one of Unicode's conformance files to its list of expected failures,
/// `Tests/ExpectedFailures/ucd/<path>.txt`, through ConformanceRunner. A case
/// is named by its place in the file: `case 1`, `case 2`, and so on.
///
/// When the system's character properties are another Unicode version's, a
/// few characters have changed class and a few cases differ: those are
/// skipped rather than failed, and the caller checks there are few.
struct UnicodeRatchet {
  /// The report's row, such as `Unicode bidi`.
  var name: String
  /// The file in the UCD mirror, such as `ucd/BidiTest.txt`.
  var path: String

  /// Checks and reports whether each case, in file order, passed.
  func check(_ passes: [Bool], sourceLocation: SourceLocation = #_sourceLocation) throws {
    let failure: Outcome =
      UnicodeConformanceFile.matchesSystemVersion
      ? .fail(expected: "the file's result", actual: "another")
      : .skip(
        .other(
          "Unicode \(UnicodeConformanceFile.fetchedVersion) data, the system has "
            + UnicodeConformanceFile.systemVersion))
    let outcomes = passes.enumerated().map { index, passed in
      CaseResult(id: "case \(index + 1)", outcome: passed ? .pass : failure)
    }
    let row = ReportRow(name: name, area: .text, suite: "ucd", path: path)
    try Ratchet(row: row).check(outcomes, sourceLocation: sourceLocation)
  }
}
