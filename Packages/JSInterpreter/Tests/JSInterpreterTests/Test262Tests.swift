import ConformanceRunner
import Foundation
import Testing

/// Conformance against test262's `test/language`, `test/built-ins`, and
/// `test/annexB`, with `test/intl402` and `test/staging` counted but not
/// run. See
/// "Conformance" in the package's `AGENT.md`.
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

  /// intl402 is counted, not run: there is no Intl, so nearly every run
  /// fails, and running them would cost CI a minute.
  @Test func intl402TestsAreCounted() throws {
    try count(folder: "intl402", reason: .needsFeature("Intl"))
  }

  /// staging is counted, not run yet: its tests are for proposals and
  /// engine-contributed tests not yet moved into the other folders.
  @Test func stagingTestsAreCounted() throws {
    try count(folder: "staging", reason: .other("staging: proposals and tests not yet moved"))
  }

  /// Reports every run in `folder` as skipped, read from the front matter.
  private func count(folder: String, reason: SkipReason) throws {
    var results: [String: [CaseResult]] = [:]
    for directory in Test262.directories(in: folder) {
      results[directory] = Test262.skipped(directory, reason: reason)
    }
    #expect(!results.isEmpty, "Run script/bootstrap to fetch test262.")
    try Test262Ratchet(folder: folder).check(results)
  }

  /// Runs every selected directory in `folder` and checks each against its
  /// expected failures. A full run reports the slow directories as skipped.
  private func run(folder: String) throws {
    var results = Test262.scoreDirectories(in: folder)
    if !Test262.isPartial {
      for directory in Test262.directories(in: folder) where !Test262.isSelected(directory) {
        results[directory] = Test262.skipped(
          directory, reason: .other("slow in a debug build: run by naming it to script/test"))
      }
    }
    try Test262Ratchet(folder: folder).check(results)
  }
}
