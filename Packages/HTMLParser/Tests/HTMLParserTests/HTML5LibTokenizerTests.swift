import Foundation
import Testing

/// The conformance ratchet: every html5lib-tests tokenizer test either passes or is listed in
/// `Tests/Fixtures/ExpectedFailures/html5lib-tests/tokenizer/<file>.txt`. A test that fails
/// without being listed is a regression; a listed test that passes must be taken off the
/// list. So the lists can only shrink.
///
/// To rewrite the lists after making tests pass:
///
///     HTMLPARSER_UPDATE_EXPECTED_FAILURES=1 script/test
@Suite struct HTML5LibTokenizerTests {
  static let suitePath = "html5lib-tests/tokenizer"

  static let suiteFolder = ExpectedFailureList.packageFolder.appending(path: "Suites/\(suitePath)")

  /// Files in the suite that are not tokenizer conformance tests. `xmlViolation.test` checks
  /// the optional coercion of a DOM into an XML infoset, which is not the tokenizer's job.
  static let excludedFileNames: Set<String> = ["xmlViolation.test"]

  static let fileNames: [String] = {
    let names = (try? FileManager.default.contentsOfDirectory(atPath: suiteFolder.path())) ?? []
    return names.filter { $0.hasSuffix(".test") && !excludedFileNames.contains($0) }.sorted()
  }()

  @Test func suiteIsPresent() {
    #expect(!Self.fileNames.isEmpty, "Suites/html5lib-tests is missing: run script/bootstrap")
  }

  /// An excluded file still counts toward the upstream total, so the report never marks the
  /// suite complete while it is skipped. Each of its tests runs from one initial state.
  @Test(arguments: excludedFileNames.sorted())
  func notRunYet(fileName: String) throws {
    let data = try Data(contentsOf: Self.suiteFolder.appending(path: fileName))
    let file = try #require(try JSONSerialization.jsonObject(with: data) as? [String: [Any]])
    try ConformanceResult(
      name: "html5lib tokenizer",
      area: .html,
      suite: "html5lib-tests",
      path: "tokenizer/\(fileName)",
      passing: 0,
      total: 0,
      upstreamTotal: file.values.reduce(0) { $0 + $1.count },
      expectedFailures: 0
    ).write()
  }

  @Test(arguments: fileNames)
  func conformance(fileName: String) throws {
    let cases = try HTML5LibTokenizerCase.load(from: Self.suiteFolder.appending(path: fileName))
    var failures: [String] = []
    var mismatches: [String] = []
    var total = 0
    for (index, testCase) in cases.enumerated() {
      for initialState in testCase.initialStates {
        total += 1
        if let mismatch = testCase.mismatch(from: initialState.state) {
          let description = testCase.description.replacing("\n", with: " ")
          let failure = "\(index) [\(initialState.name)] \(description)"
          failures.append(failure)
          mismatches.append("\(failure): \(mismatch)")
        }
      }
    }
    print("html5lib-tests tokenizer/\(fileName): \(total - failures.count)/\(total) passing")
    if ExpectedFailureList.isShowingFailures {
      print(mismatches.joined(separator: "\n"))
    }

    let list = ExpectedFailureList(suitePath: Self.suitePath, fileName: fileName)
    try ConformanceResult(
      name: "html5lib tokenizer",
      area: .html,
      suite: "html5lib-tests",
      path: "tokenizer/\(fileName)",
      passing: total - failures.count,
      total: total,
      upstreamTotal: total,
      expectedFailures: list.read().count
    ).write()
    if ExpectedFailureList.isUpdating {
      try list.write(failures)
      return
    }
    let expected = list.read()
    let unexpectedFailures = zip(failures, mismatches).filter { !expected.contains($0.0) }.map(\.1)
    let unexpectedPasses = expected.subtracting(failures).sorted()
    #expect(unexpectedFailures.isEmpty, "\(fileName): failing but not expected to")
    #expect(unexpectedPasses.isEmpty, "\(fileName): passing, so remove from \(list.url.path())")
  }
}
