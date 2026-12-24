import ConformanceRunner
import DocumentLoaderTestSupport
import Foundation
import Testing
import TextEncoding
import WebURL

@testable import DocumentLoader

/// html5lib-tests' encoding tests: each document is parsed from its bytes as `text/html` with no
/// `charset` and the windows-1252 default, as the files assume, and the encoding it ends up
/// with is compared: the sniffing algorithm's, or the one a `meta` past the prescan changed to.
///
/// `encoding/scripted/tests1.dat` is not run: it needs `document.write()`.
@Suite struct HTML5LibEncodingTests {
  static let fileNames = ["test-yahoo-jp.dat", "tests1.dat", "tests2.dat"]

  /// The ratchet of an upstream file, by its path in html5lib-tests.
  static func ratchet(_ path: String) -> Ratchet {
    Ratchet(
      row: WPTConformance.row(suite: "html5lib-tests", path), folders: WPTConformance.folders)
  }

  @Test(arguments: fileNames)
  func conformance(fileName: String) throws {
    let path = "encoding/\(fileName)"
    let file = WPTConformance.folders.suites.appending(path: "html5lib-tests/\(path)")
    try #require(
      FileManager.default.fileExists(atPath: file.path()),
      "Suites/html5lib-tests is missing: run script/bootstrap"
    )
    let cases = try HTML5LibEncodingCase.cases(in: file)
    #expect(!cases.isEmpty)
    let url = try #require(WebURL("https://html5lib.test/"))
    let results = try cases.map { testCase in
      let expected = Encoding(label: testCase.expectedLabel)
      // HTML without a `charset`: the cases are documents, and some do not look like markup
      // to MIME sniffing.
      let response = TransportResponse(url: url, contentType: "text/html", body: testCase.data)
      let loaded = try DocumentLoader().document(from: response)
      let passed = expected != nil && loaded.encoding == expected
      let outcome: Outcome =
        passed ? .pass : .fail(expected: testCase.expectedLabel, actual: loaded.encoding.name)
      return CaseResult(id: testCase.name, outcome: outcome)
    }
    try Self.ratchet(path).check(results)
  }

  @Test func scriptedIsNotRunYet() throws {
    let path = "encoding/scripted/tests1.dat"
    let file = WPTConformance.folders.suites.appending(path: "html5lib-tests/\(path)")
    let results = try HTML5LibEncodingCase.cases(in: file).map { testCase in
      CaseResult(id: testCase.name, outcome: .skip(.needsFeature("document.write()")))
    }
    try Self.ratchet(path).check(results)
  }
}
