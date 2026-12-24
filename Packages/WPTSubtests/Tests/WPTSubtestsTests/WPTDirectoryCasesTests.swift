import Foundation
import Testing
import WPTSubtests

@Suite struct WPTDirectoryCasesTests {
  let directory = WPTTestDirectory(
    path: "directory", suiteFolder: WPTSubtestCounterTests.suiteFolder)

  @Test func casesAreEveryTestFilesSubtestsByPathFromTheDirectory() throws {
    let cases = try WPTDirectoryCases(directory: directory).cases()

    #expect(
      cases.map(\.id) == [
        "feature.tentative.html",
        "nested/run-elsewhere.html",
        "reftest.html",
        "two.window.js | first",
        "two.window.js | second",
      ])
  }

  @Test func leavesOutTheFilesRunElsewhere() throws {
    let cases = try WPTDirectoryCases(
      directory: directory, excluding: ["directory/nested/run-elsewhere.html"]
    ).cases()

    #expect(!cases.map(\.id).contains("nested/run-elsewhere.html"))
    #expect(cases.count == 4)
  }

  @Test func aTentativeFilesCasesStandAsTentative() throws {
    let cases = try WPTDirectoryCases(directory: directory).cases()
    let standings = Dictionary(uniqueKeysWithValues: cases.map { ($0.id, $0.standing) })

    #expect(standings["feature.tentative.html"] == .tentative)
    #expect(standings["reftest.html"] == .some(nil))
  }

  @Test func casesCarryTheirFilesPath() throws {
    let cases = try WPTDirectoryCases(directory: directory).cases()

    #expect(cases.last?.input == "directory/two.window.js")
  }
}
