import Foundation
import Testing

/// Conformance against test262. See "Conformance" in the package's `AGENT.md`.
@Suite struct Test262Tests {
  private static let isRecording =
    ProcessInfo.processInfo.environment["JSLEXER_RECORD_EXPECTED_FAILURES"] != nil

  /// Directories whose negative syntax tests are about the lexical grammar.
  private static let lexicalDirectories = [
    "annexB/language/comments",
    "annexB/language/literals",
    "language/comments",
    "language/identifiers",
    "language/line-terminators",
    "language/literals",
    "language/punctuators",
    "language/white-space",
  ]

  @Test func suiteIsFetched() {
    #expect(!Test262.directories().isEmpty, "Run script/bootstrap to fetch test262.")
  }

  /// Every test that is not a negative syntax test must tokenize without a lexical error.
  @Test func positiveTestsTokenize() async throws {
    let results = await Test262.scoreDirectories { directory in
      var result = Test262.DirectoryResult()
      for fileName in Test262.testFileNames(in: directory) {
        let outcome = Test262.tokenize(fileName, in: directory)
        if outcome?.metadata.isNegativeSyntax == true { continue }
        result.testCount += 1
        if outcome == nil || outcome?.error != nil {
          result.failures.append(fileName)
        }
      }
      return result
    }
    let upstreamTotal = Test262.upstreamTestCount { !$1.isNegativeSyntax }
    try check(results, against: ExpectedFailures(list: "Tokenize"), upstreamTotal: upstreamTotal)
  }

  /// In the directories about the lexical grammar, every negative syntax test must be a lexical error.
  /// The expected failures are the tests whose error only a parser can find.
  @Test func negativeLexicalTestsAreRejected() async throws {
    let results = await Test262.scoreDirectories { directory in
      var result = Test262.DirectoryResult()
      guard Self.isLexical(directory) else { return result }
      for fileName in Test262.testFileNames(in: directory) {
        guard let outcome = Test262.tokenize(fileName, in: directory),
          outcome.metadata.isNegativeSyntax
        else {
          continue
        }
        result.testCount += 1
        if outcome.error == nil {
          result.failures.append(fileName)
        }
      }
      return result
    }
    let upstreamTotal = Test262.upstreamTestCount { Self.isLexical($0) && $1.isNegativeSyntax }
    try check(results, against: ExpectedFailures(list: "Reject"), upstreamTotal: upstreamTotal)
  }

  /// Whether `directory` is one of `lexicalDirectories` or inside one.
  private static func isLexical(_ directory: String) -> Bool {
    lexicalDirectories.contains { directory == $0 || directory.hasPrefix($0 + "/") }
  }

  private func check(
    _ results: [String: Test262.DirectoryResult], against expected: ExpectedFailures,
    upstreamTotal: Int
  ) throws {
    if Self.isRecording {
      try expected.record(results)
    }
    let (testCount, passCount) = expected.check(results)
    print("test262 \(expected.list): \(passCount) / \(testCount) passing")
    let expectedFailureCount = expected.directories().reduce(0) {
      $0 + expected.fileNames(in: $1).count
    }
    try ConformanceResult(
      name: "test262 \(expected.list.lowercased())",
      area: .javaScript,
      suite: "test262",
      path: "test",
      passing: passCount,
      total: testCount,
      upstreamTotal: upstreamTotal,
      expectedFailures: expectedFailureCount
    ).write()
  }
}
