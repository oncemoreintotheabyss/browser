import ConformanceRunner
import JSNumerics
import Testing

/// nativejson-benchmark's conformance data against Infra's JSON parser and serializer, under the
/// ratchet.
@Suite struct NativeJSONBenchmarkTests {
  /// `data/jsonchecker`, JSON_checker's files: every `pass` file must parse and every `fail`
  /// file must fail. Upstream marks two `fail` files `_EXCLUDE`, since RFC 8259 allows what they
  /// test (a scalar at the top, deep nesting); they are skipped.
  @Test func jsonChecker() throws {
    let files = try JSONSuiteFile.all(in: "nativejson-benchmark/data/jsonchecker")
    #expect(!files.isEmpty, "Run script/bootstrap to fetch nativejson-benchmark.")

    let results = files.map { file in
      CaseResult(id: file.name, outcome: Self.checkerOutcome(of: file))
    }
    try Ratchet(row: Self.row(path: "data/jsonchecker")).check(results)
  }

  /// `data/roundtrip`: each text must parse and serialize back to the same text.
  @Test func roundtrip() throws {
    let files = try JSONSuiteFile.all(in: "nativejson-benchmark/data/roundtrip")
    #expect(!files.isEmpty, "Run script/bootstrap to fetch nativejson-benchmark.")

    let results = files.map { file in
      CaseResult(id: file.name, outcome: Self.roundtripOutcome(of: file))
    }
    try Ratchet(row: Self.row(path: "data/roundtrip")).check(results)
  }

  static func row(path: String) -> ReportRow {
    ReportRow(
      name: "nativejson-benchmark", area: .javaScript, suite: "nativejson-benchmark", path: path,
      spec: "infra")
  }

  private static func checkerOutcome(of file: JSONSuiteFile) -> Outcome {
    if file.name.contains("_EXCLUDE") {
      return .skip(.other("excluded upstream: RFC 8259 allows it"))
    }
    let parses = file.parsed != nil
    if file.name.hasPrefix("pass") {
      return parses ? .pass : .fail(expected: "parses", actual: "fails")
    }
    return parses ? .fail(expected: "fails", actual: "parses") : .pass
  }

  private static func roundtripOutcome(of file: JSONSuiteFile) -> Outcome {
    let text = String(decoding: file.bytes, as: UTF8.self)
    guard let value = file.parsed else { return .fail(expected: text, actual: "fails to parse") }

    let serialized = value.serializeToJSONString { numberToString($0) }
    return serialized == text ? .pass : .fail(expected: text, actual: serialized)
  }
}
