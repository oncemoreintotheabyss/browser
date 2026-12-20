import Testing

@testable import JSRegExp

@Suite struct MatcherLimitTests {
  @Test func stepLimitStopsCatastrophicBacktracking() throws {
    let matcher = JSRegExpMatcher(pattern: try parse("^(a*)*b$"))
    let input = Array(String(repeating: "a", count: 40).utf16)
    #expect(throws: JSRegExpStepLimitExceeded(stepLimit: 100_000)) {
      try matcher.exec(input, lastIndex: 0, stepLimit: 100_000)
    }
  }

  @Test func defaultStepLimitIsJavaScriptCoresMatchLimit() throws {
    #expect(JSRegExpMatcher.defaultStepLimit == 100_000_000)
    let matcher = JSRegExpMatcher(pattern: try parse("^(a+)+$"))
    let input = Array((String(repeating: "a", count: 40) + "b").utf16)
    #expect(throws: JSRegExpStepLimitExceeded(stepLimit: JSRegExpMatcher.defaultStepLimit)) {
      try matcher.exec(input, lastIndex: 0, stepLimit: JSRegExpMatcher.defaultStepLimit)
    }
  }

  @Test func stepLimitAllowsOrdinaryMatches() throws {
    let matcher = JSRegExpMatcher(pattern: try parse("b+"))
    let match = try matcher.exec(Array("aaabbb".utf16), lastIndex: 0, stepLimit: 100)
    #expect(match?.range == 3..<6)
  }

  @Test func longInputsDoNotNeedADeepStack() throws {
    let input = Array(String(repeating: "ab", count: 200_000).utf16)
    let groups = JSRegExpMatcher(pattern: try parse("^(?:(a)|b)*$"))
    #expect(try groups.exec(input, lastIndex: 0)?.captures == [0..<400_000, nil])
    let lazy = JSRegExpMatcher(pattern: try parse("^[ab]*?$"))
    #expect(try lazy.exec(input, lastIndex: 0)?.range == 0..<400_000)
    let backward = JSRegExpMatcher(pattern: try parse("$(?<=^[ab]*)"))
    #expect(try backward.exec(input, lastIndex: 0)?.range == 400_000..<400_000)
  }
}
