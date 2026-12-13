import Foundation
import Testing
import WPTSubtests

@Suite struct WPTSubtestCasesTests {
  func cases(_ path: String) throws -> [String] {
    let file = WPTTestFile(path: path, suiteFolder: WPTSubtestCounterTests.suiteFolder)
    return try WPTSubtestCases(file: file).cases().map(\.id)
  }

  @Test func aScriptsCasesAreItsSubtests() throws {
    #expect(try cases("example/sync.any.js") == ["addition", "truth", "a timeout"])
  }

  @Test func aReftestIsOneCaseNamedByItsPath() throws {
    #expect(try cases("example/reftest.html") == ["example/reftest.html"])
  }

  @Test func casesCarryTheSubtestNames() throws {
    let file = WPTTestFile(
      path: "example/sync.any.js", suiteFolder: WPTSubtestCounterTests.suiteFolder)
    #expect(
      try WPTSubtestCases(file: file).cases().map(\.input) == ["addition", "truth", "a timeout"])
  }

  @Test func aFileWithNoSubtestFoundIsOneCaseNamedByItsPath() throws {
    #expect(try cases("empty/no-subtests.any.js") == ["empty/no-subtests.any.js"])
  }
}
