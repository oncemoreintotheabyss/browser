import Foundation
import Testing

@testable import WebSecurity

/// The httpwg structured field tests, run under the ratchet: parsing, then serializing what was
/// parsed, for every file at the suite's root; serializing, for `serialisation-tests/`.
@Suite struct StructuredFieldConformanceTests {
  static let suite = "structured-field-tests"

  static let parsingFiles = files(in: "")

  static let serializationFiles = files(in: "serialisation-tests/")

  static func files(in folder: String) -> [String] {
    let url = Suite.url("\(suite)/\(folder)")
    let names = (try? FileManager.default.contentsOfDirectory(atPath: url.path())) ?? []
    return names.filter { $0.hasSuffix(".json") }.sorted().map { folder + $0 }
  }

  static func records(_ path: String) throws -> [[String: Any]] {
    let data = try Data(contentsOf: Suite.url("\(suite)/\(path)"))
    return try JSONSerialization.jsonObject(with: data) as? [[String: Any]] ?? []
  }

  @Test func suiteIsPresent() {
    #expect(!Self.parsingFiles.isEmpty, "run script/bootstrap")
    #expect(!Self.serializationFiles.isEmpty, "run script/bootstrap")
  }

  @Test(arguments: parsingFiles) func parsing(path: String) throws {
    let outcomes = try Self.records(path).map { record in
      let testCase = try StructuredFieldTestCase(record)
      return Outcome(name: Suite.escaped(testCase.name), passed: Self.parses(testCase))
    }
    try Ratchet(
      name: "structured-field-tests", suite: Self.suite, path: path, runsWholeFile: true
    ).check(outcomes)
  }

  @Test(arguments: serializationFiles) func serializing(path: String) throws {
    let outcomes = try Self.records(path).map { record in
      let testCase = try StructuredFieldTestCase(record)
      let serialized = testCase.expected?.serialized
      let passed =
        testCase.mustFail ? serialized == nil : serialized == testCase.expectedSerialization
      return Outcome(name: Suite.escaped(testCase.name), passed: passed)
    }
    try Ratchet(
      name: "structured-field-tests", suite: Self.suite, path: path, runsWholeFile: true
    ).check(outcomes)
  }

  /// A must-fail case passes when parsing fails. Any other case passes when the parsed value is
  /// the expected one and serializes to the canonical form, or when parsing fails and the case
  /// may fail.
  static func parses(_ testCase: StructuredFieldTestCase) -> Bool {
    guard let parsed = testCase.parse() else { return testCase.mustFail || testCase.canFail }
    guard !testCase.mustFail else { return false }

    return parsed == testCase.expected && parsed.serialized == testCase.expectedSerialization
  }
}
