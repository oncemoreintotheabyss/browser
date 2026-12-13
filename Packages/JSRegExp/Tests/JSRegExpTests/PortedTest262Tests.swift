import ConformanceRunner
import Foundation
import Testing

@testable import JSRegExp

/// The cases `script/port-test262` extracts from test262's `built-ins/RegExp` (see "Conformance"
/// in the package's `AGENT.md`). Strings and patterns are JavaScript source text.
@Suite struct PortedTest262Tests {
  struct Fixture<Case: Decodable>: Decodable {
    let commit: String
    let cases: [Case]
  }

  struct MatchCase: Decodable {
    let file: String
    let pattern: String
    let flags: String
    let input: String
    let matches: Bool
    let captures: [String?]?
    let index: Int?
  }

  struct SyntaxErrorCase: Decodable {
    let file: String
    let pattern: String?
    let flags: String?
    let patternString: String?
    let flagsString: String?
  }

  private func load<Case: Decodable>(_ name: String) throws -> [Case] {
    let fixtures = ConformanceRows.folders.expectedFailures.deletingLastPathComponent()
    let url = fixtures.appending(path: "Fixtures/test262/\(name)")
    return try JSONDecoder().decode(Fixture<Case>.self, from: Data(contentsOf: url)).cases
  }

  /// Names each case by its file and its position among that file's cases.
  private func names(_ files: [String]) -> [String] {
    var seen: [String: Int] = [:]
    return files.map { file in
      seen[file, default: 0] += 1
      return "\(file) #\(seen[file] ?? 0)"
    }
  }

  @Test func matches() throws {
    let cases: [MatchCase] = try load("matches.json")
    let results = zip(names(cases.map(\.file)), cases).map { name, testCase in
      let failure = run(testCase)
      let outcome = failure.map { Outcome.fail(expected: "a match as stated", actual: $0) }
      return CaseResult(id: name, outcome: outcome ?? .pass)
    }
    try ConformanceRows.checkPorted("matches", results)
  }

  @Test func syntaxErrors() throws {
    let cases: [SyntaxErrorCase] = try load("syntax-errors.json")
    let results = zip(names(cases.map(\.file)), cases).map { name, testCase in
      CaseResult(
        id: name,
        outcome: parses(testCase) ? .fail(expected: "a SyntaxError", actual: "parsed") : .pass)
    }
    try ConformanceRows.checkPorted("syntax-errors", results)
  }

  private func run(_ testCase: MatchCase) -> String? {
    let source = testCase.pattern.utf16
    guard let flags = try? JSRegExpFlags(source: testCase.flags.utf16),
      let pattern = try? JSRegExpPattern(source: source, flags: flags)
    else { return "did not parse" }
    let input = JavaScriptText.stringValue(testCase.input[...])
    let match = try? JSRegExpMatcher(pattern: pattern).exec(input, lastIndex: 0)
    guard (match != nil) == testCase.matches else {
      return testCase.matches ? "did not match" : "matched"
    }
    guard let match else { return nil }
    if let index = testCase.index, index != match.range.lowerBound {
      return "matched at \(match.range.lowerBound), not \(index)"
    }
    if let captures = testCase.captures {
      let actual = match.captures.map { $0.map { Array(input[$0]) } }
      let expected = captures.map { $0.map { JavaScriptText.stringValue($0[...]) } }
      if actual != expected { return "captured \(actual), not \(expected)" }
    }
    return nil
  }

  private func parses(_ testCase: SyntaxErrorCase) -> Bool {
    let source =
      testCase.patternString.map { JavaScriptText.stringValue($0[...]) }
      ?? Array((testCase.pattern ?? "").utf16)
    let flags =
      testCase.flagsString.map { JavaScriptText.stringValue($0[...]) }
      ?? Array((testCase.flags ?? "").utf16)
    guard let parsedFlags = try? JSRegExpFlags(source: flags) else { return false }
    return (try? JSRegExpPattern(source: source, flags: parsedFlags)) != nil
  }
}
