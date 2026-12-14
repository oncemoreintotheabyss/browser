// A fixture for the conformance specs: tests that run a ratchet on ConformanceRunner.
import ConformanceRunner
import Testing

@Test func conformance() throws {
  try Ratchet(row: row, folders: folders).check(results)
}
