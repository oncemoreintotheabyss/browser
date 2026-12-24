import Foundation
import Testing

/// How one JSONTestSuite file is fed to `JSON.parse` and scored.
@Suite struct JSONTestRunTests {
  @Test func acceptsATextThatParses() {
    let run = JSONTestRun(bytes: Data("[1]".utf8))

    #expect(run.outcome() == .parsed)
  }

  @Test func reportsASyntaxError() {
    let run = JSONTestRun(bytes: Data("[1,]".utf8))

    #expect(run.outcome() == .syntaxError)
  }

  @Test func decodesInvalidUTF8WithReplacement() {
    let run = JSONTestRun(bytes: Data([0x22, 0xFF, 0x22]))

    #expect(run.text == "\"\u{FFFD}\"")
  }

  @Test func stripsAByteOrderMark() {
    let run = JSONTestRun(bytes: Data([0xEF, 0xBB, 0xBF, 0x7B, 0x7D]))

    #expect(run.text == "{}")
  }

  @Test func scoresAnAcceptedFileByWhetherItParses() {
    #expect(JSONTestRun.passes(.accept, outcome: .parsed))
    #expect(!JSONTestRun.passes(.accept, outcome: .syntaxError))
  }

  @Test func scoresARejectedFileByWhetherItThrowsASyntaxError() {
    #expect(JSONTestRun.passes(.reject, outcome: .syntaxError))
    #expect(!JSONTestRun.passes(.reject, outcome: .parsed))
    #expect(!JSONTestRun.passes(.reject, outcome: .otherError("RangeError")))
  }
}
