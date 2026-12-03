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
  static let packageFolder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  static let suiteFolder = packageFolder.appending(path: "Suites/html5lib-tests/tokenizer")

  static let expectedFailuresFolder = packageFolder.appending(
    path: "Tests/Fixtures/ExpectedFailures/html5lib-tests/tokenizer"
  )

  /// Files in the suite that are not tokenizer conformance tests. `xmlViolation.test` checks
  /// the optional coercion of a DOM into an XML infoset, which is not the tokenizer's job.
  static let excludedFileNames: Set<String> = ["xmlViolation.test"]

  static let fileNames: [String] = {
    let names = (try? FileManager.default.contentsOfDirectory(atPath: suiteFolder.path())) ?? []
    return names.filter { $0.hasSuffix(".test") && !excludedFileNames.contains($0) }.sorted()
  }()

  static let isUpdatingExpectedFailures =
    ProcessInfo.processInfo.environment["HTMLPARSER_UPDATE_EXPECTED_FAILURES"] != nil

  /// Set `HTMLPARSER_SHOW_FAILURES` to print what each failing test produced instead.
  static let isShowingFailures =
    ProcessInfo.processInfo.environment["HTMLPARSER_SHOW_FAILURES"] != nil

  @Test func suiteIsPresent() {
    #expect(!Self.fileNames.isEmpty, "Suites/html5lib-tests is missing: run script/bootstrap")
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
    if Self.isShowingFailures {
      print(mismatches.joined(separator: "\n"))
    }

    let listURL = Self.expectedFailuresFolder.appending(path: "\(fileName).txt")
    if Self.isUpdatingExpectedFailures {
      try Self.writeExpectedFailures(failures, to: listURL)
      return
    }
    let expected = Self.readExpectedFailures(from: listURL)
    let unexpectedFailures = zip(failures, mismatches).filter { !expected.contains($0.0) }.map(\.1)
    let unexpectedPasses = expected.subtracting(failures).sorted()
    #expect(unexpectedFailures.isEmpty, "\(fileName): failing but not expected to")
    #expect(unexpectedPasses.isEmpty, "\(fileName): passing, so remove from \(listURL.path())")
  }

  private static func readExpectedFailures(from url: URL) -> Set<String> {
    guard let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
    return Set(text.split(separator: "\n").map(String.init))
  }

  private static func writeExpectedFailures(_ failures: [String], to url: URL) throws {
    if failures.isEmpty {
      try? FileManager.default.removeItem(at: url)
      return
    }
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    let text = failures.joined(separator: "\n") + "\n"
    try text.write(to: url, atomically: true, encoding: .utf8)
  }
}
