import Foundation
import Testing

@testable import WPTSubtests

@Suite struct WPTPortedFileTests {
  func ported(_ path: String) -> WPTPortedFile {
    WPTPortedFile(file: WPTTestFile(path: path, suiteFolder: WPTSubtestCounterTests.suiteFolder))
  }

  @Test func matchedCasesAreUpstreamsSubtestsWithTheRestSkipped() throws {
    let matched = try ported("example/sync.any.js").matched(
      [(name: "truth", outcome: .pass)], notPorted: .needsScripting)
    #expect(matched.results.map(\.id) == ["addition", "truth", "a timeout"])
    let notPorted = matched.results.filter { $0.outcome == .skip(.needsScripting) }
    #expect(notPorted.map(\.id) == ["addition", "a timeout"])
    #expect(matched.unknownNames.isEmpty)
  }

  @Test func aPortedNameUpstreamDoesNotHaveIsUnknown() throws {
    let matched = try ported("example/sync.any.js").matched(
      [(name: "falsehood", outcome: .pass)], notPorted: .needsScripting)
    #expect(matched.unknownNames == ["falsehood"])
  }

  @Test func aFileWithNoNamedSubtestIsItsPortedCases() throws {
    let matched = try ported("example/reftest.html").matched(
      [(name: "matches", outcome: .pass)], notPorted: .needsScripting)
    #expect(matched.results.map(\.id) == ["matches"])
  }

  @Test func paddedCasesFillUpToUpstreamsCount() throws {
    let mine = WPTPortedFile.numbered([(name: "mine", outcome: .pass)])
    let results = try ported("example/sync.any.js").padded(mine, notPorted: .needsScripting)
    #expect(results.map(\.id) == ["mine", "not ported 1", "not ported 2"])
  }

  @Test func paddingNeverDropsAPortedCase() throws {
    let mine = WPTPortedFile.numbered([
      (name: "one", outcome: .pass),
      (name: "one", outcome: .pass),
    ])
    let results = try ported("example/reftest.html").padded(mine, notPorted: .needsScripting)
    #expect(results.map(\.id) == ["one", "one (2)"])
  }
}
