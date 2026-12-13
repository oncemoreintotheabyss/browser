import ConformanceRunner
import Foundation
import Testing
import TextEncoding
import WebURL

@testable import DocumentLoader

/// web-platform-tests' `mimesniff/mime-types/charset-parameter.window.js`, run over its data:
/// each navigable `text/html` input of `mime-types.json` is the `Content-Type` of a response
/// whose body (what `resources/mime-charset.py` sends) starts `<meta charset=utf-8>`, and the
/// document's encoding must be the case's `encoding`, or UTF-8 when it is null. A `charset` in
/// `Content-Type` beats `<meta>`.
///
/// Reported under MIMESniffing's row, "wpt mimesniff", since the file is in its folder.
@Suite struct WPTCharsetParameterTests {
  static let upstreamFile = "mimesniff/mime-types/charset-parameter.window.js"
  static let dataFile = "mimesniff/mime-types/resources/mime-types.json"
  static let resource = "mimesniff/mime-types/resources/mime-charset.py"

  /// The subtest that fetches the data, which upstream counts as a test of its own.
  static let loadingData = "Loading data…"

  struct Case {
    var input: String
    var encoding: String?
  }

  /// The cases upstream makes a test of: those with `navigable` and `encoding` (null counts),
  /// whose input is a header value as is.
  static func cases() throws -> [Case] {
    let data = try Data(contentsOf: WPTDocument.folder.appending(path: dataFile))
    let entries = try JSONSerialization.jsonObject(with: data) as? [Any] ?? []
    return entries.compactMap { entry in
      guard let record = entry as? [String: Any],
        record["navigable"] != nil,
        let encoding = record["encoding"],
        let input = record["input"] as? String,
        isByteCompatible(input)
      else { return nil }
      return Case(input: input, encoding: encoding as? String)
    }
  }

  /// Upstream's `isByteCompatible(str) === "compatible"`: no leading or trailing HTTP
  /// whitespace, no code point above U+00FF, and no NUL, LF, or CR.
  static func isByteCompatible(_ input: String) -> Bool {
    let whitespace: Set<Unicode.Scalar> = ["\t", " ", "\n", "\r"]
    let scalars = input.unicodeScalars
    if let first = scalars.first, whitespace.contains(first) { return false }
    if let last = scalars.last, whitespace.contains(last) { return false }
    return scalars.allSatisfy { $0.value <= 0xFF && !["\0", "\n", "\r"].contains($0) }
  }

  static func passes(_ testCase: Case) throws -> Bool {
    let file = WPTDocument.file(at: resource)
    guard let body = FileManager.default.contents(atPath: file.path()),
      let url = WebURL("http://web-platform.test/\(resource)")
    else { return false }
    let response = TransportResponse(url: url, contentType: testCase.input, body: Array(body))
    let loaded = try DocumentLoader().document(from: response)
    return loaded.encoding.name == (testCase.encoding ?? "UTF-8")
  }

  @Test func readsEveryCaseUpstreamRuns() throws {
    #expect(try Self.cases().count == 41)
  }

  @Test func conformance() throws {
    try #require(
      FileManager.default.fileExists(
        atPath: WPTDocument.folder.appending(path: Self.upstreamFile).path()),
      "Suites/wpt is missing: run script/bootstrap"
    )
    let cases = try Self.cases()
    let outcomes =
      [(name: Self.loadingData, outcome: WPTConformance.outcome(!cases.isEmpty))]
      + cases.map { testCase in
        let passed = (try? Self.passes(testCase)) ?? false
        return (name: testCase.input, outcome: WPTConformance.outcome(passed))
      }
    let row = WPTConformance.row(Self.upstreamFile, name: "wpt mimesniff", area: .networking)
    try WPTConformance.checkPorted(Self.upstreamFile, outcomes: outcomes, row: row)
  }
}
