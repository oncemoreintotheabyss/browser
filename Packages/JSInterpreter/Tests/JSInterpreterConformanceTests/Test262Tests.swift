import ConformanceRunner
import Foundation
import Testing

/// Conformance against test262's `test/language`, `test/built-ins`,
/// `test/annexB`, `test/intl402`, and `test/staging`. See "Conformance" in the package's `AGENT.md`.
///
/// Serialized, so the folders never run at once: each already scores
/// its directories on several threads.
@Suite(.serialized) struct Test262Tests {
  @Test(arguments: Test262.folders) func suiteIsFetched(folder: String) {
    #expect(!Test262.directories(in: folder).isEmpty, "Run script/bootstrap to fetch test262.")
  }

  @Test func languageTestsPassOrAreExpectedToFail() throws {
    try run(folder: "language")
  }

  @Test func builtInsTestsPassOrAreExpectedToFail() throws {
    try run(folder: "built-ins")
  }

  @Test func annexBTestsPassOrAreExpectedToFail() throws {
    try run(folder: "annexB")
  }

  @Test func intl402TestsPassOrAreExpectedToFail() throws {
    try run(folder: "intl402")
  }

  /// staging: tests for proposals and engine-contributed tests not yet
  /// moved into the other folders.
  @Test func stagingTestsPassOrAreExpectedToFail() throws {
    try run(folder: "staging")
  }

  /// Runs every selected directory in `folder` and checks each against its
  /// expected failures. A full run reports the slow directories as skipped,
  /// but for those JSRegExp reports.
  private func run(folder: String) throws {
    var results = Test262.scoreDirectories(in: folder)
    if !Test262.isPartial {
      for directory in Test262.directories(in: folder)
      where !Test262.isSelected(directory) && !Test262.isReportedByJSRegExp(directory) {
        results[directory] = Test262.skipped(
          directory, reason: .other("slow in a debug build: run by naming it to script/test"))
      }
    }
    try Test262Ratchet(folder: folder).check(results)
  }
}
