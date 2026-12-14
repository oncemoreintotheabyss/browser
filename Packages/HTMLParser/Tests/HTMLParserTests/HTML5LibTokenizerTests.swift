import ConformanceRunner
import Foundation
import Testing

/// The conformance ratchet for the tokenizer, on ConformanceRunner: every html5lib-tests
/// tokenizer test, from each of its initial states, either passes or is listed in
/// `Tests/ExpectedFailures/html5lib-tests/tokenizer/<file>.txt`.
@Suite struct HTML5LibTokenizerTests {
  static let folders = PackageFolders(containing: #filePath)

  static let suiteFolder = folders.suites.appending(path: "html5lib-tests/tokenizer")

  /// Files in the suite that are not tokenizer conformance tests. `xmlViolation.test` checks
  /// the optional coercion of a DOM into an XML infoset, which is not the tokenizer's job.
  static let excludedFileNames: Set<String> = ["xmlViolation.test"]

  static let fileNames: [String] = {
    let path = suiteFolder.path(percentEncoded: false)
    let names = (try? FileManager.default.contentsOfDirectory(atPath: path)) ?? []
    return names.filter { $0.hasSuffix(".test") && !excludedFileNames.contains($0) }.sorted()
  }()

  static func ratchet(_ fileName: String) -> Ratchet {
    let row = ReportRow(
      name: "html5lib tokenizer", area: .html, suite: "html5lib-tests",
      path: "tokenizer/\(fileName)", spec: "html")
    return Ratchet(row: row, folders: folders)
  }

  @Test func suiteIsPresent() {
    #expect(!Self.fileNames.isEmpty, "Suites/html5lib-tests is missing: run script/bootstrap")
  }

  /// An excluded file still counts toward the upstream total, so the report never marks the
  /// suite complete while it is skipped. Each of its tests runs from one initial state.
  @Test(arguments: excludedFileNames.sorted())
  func notRunYet(fileName: String) throws {
    let data = try Data(contentsOf: Self.suiteFolder.appending(path: fileName))
    let file = try #require(try JSONSerialization.jsonObject(with: data) as? [String: [Any]])
    let results = file.keys.sorted().flatMap { key in
      (file[key] ?? []).indices.map { index in
        CaseResult(
          id: "\(key) \(index)",
          outcome: .skip(.other("coercing a DOM into an XML infoset, not the tokenizer's job")))
      }
    }
    try Self.ratchet(fileName).check(results)
  }

  @Test(arguments: fileNames)
  func conformance(fileName: String) throws {
    let cases = try HTML5LibTokenizerCase.load(from: Self.suiteFolder.appending(path: fileName))
    var results: [CaseResult] = []
    for (index, testCase) in cases.enumerated() {
      for initialState in testCase.initialStates {
        let description = testCase.description.replacing("\n", with: " ")
        results.append(
          CaseResult(
            id: "\(index) [\(initialState.name)] \(description)",
            outcome: testCase.outcome(from: initialState.state)))
      }
    }
    try Self.ratchet(fileName).check(results)
  }
}
