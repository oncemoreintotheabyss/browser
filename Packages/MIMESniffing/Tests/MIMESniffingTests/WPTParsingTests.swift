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
    for fileName in ["mime-types.json", "generated-mime-types.json"] {
      let cases = try MIMETypeTests.parsingFile(fileName).cases().map(\.input)
      for testCase in cases where Self.isHeaderValue(testCase.input) {
        let extracted = MIMEType.extract(fromContentType: testCase.input)?.serialized
        outcomes.append(
          (
            name: testCase.input + " (Request/Response)",
            outcome: .comparing(expected: testCase.output ?? "", actual: extracted ?? "")
          ))
      }
    }
    #expect(WPTNotRunYetTests.filesRun.contains(Self.upstreamFile))
    try WPTConformance.checkPortedPart(Self.upstreamFile, outcomes: outcomes)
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
