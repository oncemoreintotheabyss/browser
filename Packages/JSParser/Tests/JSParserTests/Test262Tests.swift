import ConformanceRunner
import Foundation
import Testing

/// Conformance against test262. See "Conformance" in the package's `AGENT.md`.
@Suite struct Test262Tests {
  @Test func suiteIsFetched() {
    #expect(!Test262.directories().isEmpty, "Run script/bootstrap to fetch test262.")
  }

  /// Every negative syntax test must be rejected, and every other test must parse, in each mode its
  /// flags call for. The whole suite is parsed once and scored under both ratchets.
  @Test func testsParseOrAreRejected() throws {
    let results = Test262.scoreDirectories()
    try Test262Ratchet(name: "test262 parse", list: "Parse").check(results.mapValues(\.parse))
    try Test262Ratchet(name: "test262 reject", list: "Reject").check(results.mapValues(\.reject))
  }
}
