import ConformanceRunner
import Testing

@testable import MIMESniffing

/// web-platform-tests' `mimesniff/mime-types/parsing.any.js`, the "(Request/Response)" half,
/// run over the same data files as `MIMETypeTests`. For an input that is a header value, the
/// test reads the type of the body of a `Request` and a `Response` whose one header is
/// `Content-Type: <input>`, which Fetch's "extract a MIME type" decides: serialized, or empty on
/// failure.
///
/// Only these subtests are reported here, with an upstream total of their own. Fetch runs the
/// whole page through WPTTestharness and reports the rest: "Loading data…", the "(Blob/File)"
/// half, and the "(Request/Response)" subtests whose input is not a header value (a code point
/// above U+00FF, or NUL, LF, or CR), which test Fetch's header value check. Inputs with leading
/// or trailing HTTP whitespace have no "(Request/Response)" test upstream.
@Suite struct WPTParsingTests {
  static let upstreamFile = "mimesniff/mime-types/parsing.any.js"

  @Test func requestAndResponse() throws {
    var outcomes: [(name: String, outcome: Outcome)] = []
    var errata = try WPTConformance.errata(Self.upstreamFile)
    var errataApplied = 0
    for fileName in ["mime-types.json", "generated-mime-types.json"] {
      let cases = try MIMETypeTests.parsingFile(fileName).cases().map(\.input)
      for testCase in cases where Self.isHeaderValue(testCase.input) {
        let name = testCase.input + " (Request/Response)"
        var outcome = Self.outcome(of: testCase)
        if let erratum = errata.removeValue(forKey: CaseID.oneLine(name)) {
          #expect(outcome != .pass, "\(name) passes as upstream states it: delete the erratum")
          outcome =
            try erratum.corrected(as: MIMETypeTests.ParsingCase.self).map(Self.outcome(of:))
            ?? .skip(.other("upstream is wrong, and the correction cannot be stated"))
          errataApplied += 1
        }
        outcomes.append((name: name, outcome: outcome))
      }
    }
    #expect(errata.isEmpty, "Errata that name no case: \(errata.keys.sorted())")
    #expect(WPTNotRunYetTests.filesRun.contains(Self.upstreamFile))
    try WPTConformance.checkPortedPart(
      Self.upstreamFile, outcomes: outcomes, errata: errataApplied)
  }

  /// The type of a body whose one header is `Content-Type: <input>`, against the output.
  static func outcome(of testCase: MIMETypeTests.ParsingCase) -> Outcome {
    let extracted = MIMEType.extract(fromContentType: testCase.input)?.serialized
    return .comparing(expected: testCase.output ?? "", actual: extracted ?? "")
  }

  /// What the file's `isByteCompatible` calls "compatible": no leading or trailing HTTP
  /// whitespace, and every code point a byte other than NUL, LF, and CR.
  static func isHeaderValue(_ input: String) -> Bool {
    let whitespace: Set<Unicode.Scalar> = ["\t", "\n", "\r", " "]
    let scalars = input.unicodeScalars
    if let first = scalars.first, whitespace.contains(first) { return false }
    if let last = scalars.last, whitespace.contains(last) { return false }
    return scalars.allSatisfy { $0.value <= 0xFF && !["\0", "\n", "\r"].contains($0) }
  }
}
