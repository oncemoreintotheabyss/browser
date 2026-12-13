import ConformanceRunner
import Foundation
import Testing

/// Conformance against test262. See "Conformance" in the package's `AGENT.md`.
@Suite struct Test262Tests {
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
      var outcomes: [CaseResult] = []
      for fileName in Test262.testFileNames(in: directory) {
        let tokenized = Test262.tokenize(fileName, in: directory)
        if tokenized?.metadata.isNegativeSyntax == true { continue }
        outcomes.append(CaseResult(id: fileName, outcome: Self.tokenizeOutcome(tokenized)))
      }
      return outcomes
    }
    try Test262Ratchet(name: "test262 tokenize", list: "Tokenize").check(results)
  }

  /// In the directories about the lexical grammar, every negative syntax test must be a lexical error.
  /// The expected failures are the tests whose error only a parser can find.
  @Test func negativeLexicalTestsAreRejected() async throws {
    let results = await Test262.scoreDirectories { directory in
      var outcomes: [CaseResult] = []
      guard Self.isLexical(directory) else { return outcomes }
      for fileName in Test262.testFileNames(in: directory) {
        guard let tokenized = Test262.tokenize(fileName, in: directory),
          tokenized.metadata.isNegativeSyntax
        else {
          continue
        }
        let outcome: Outcome =
          tokenized.error == nil
          ? .fail(expected: "a lexical error", actual: "tokenized") : .pass
        outcomes.append(CaseResult(id: fileName, outcome: outcome))
      }
      return outcomes
    }
    try Test262Ratchet(name: "test262 reject", list: "Reject").check(results)
  }

  /// A test that is not a negative syntax test passes when it tokenizes to the end.
  private static func tokenizeOutcome(_ tokenized: Test262.Outcome?) -> Outcome {
    guard let tokenized else { return .error("not readable as UTF-8") }
    guard let error = tokenized.error else { return .pass }
    return .fail(expected: "tokenizes", actual: "\(error)")
  }

  /// Whether `directory` is one of `lexicalDirectories` or inside one.
  private static func isLexical(_ directory: String) -> Bool {
    lexicalDirectories.contains { directory == $0 || directory.hasPrefix($0 + "/") }
  }
}
