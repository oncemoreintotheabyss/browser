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

  @Test(arguments: fileNames)
  func conformance(fileName: String) throws {
    let upstreamPath = "html5lib-tests/encoding/\(fileName)"
    let file = Ratchet.suites.appending(path: upstreamPath)
    try #require(
      FileManager.default.fileExists(atPath: file.path()),
      "Suites/html5lib-tests is missing: run script/bootstrap"
    )
    let cases = try HTML5LibEncodingCase.cases(in: file)
    #expect(!cases.isEmpty)
    let url = try #require(WebURL("https://html5lib.test/"))
    let outcomes = try cases.map { testCase in
      let expected = Encoding(label: testCase.expectedLabel)
      // HTML without a `charset`: the cases are documents, and some do not look like markup
      // to MIME sniffing.
      let response = TransportResponse(url: url, contentType: "text/html", body: testCase.data)
      let loaded = try DocumentLoader().document(from: response)
      return (name: testCase.name, passed: expected != nil && loaded.encoding == expected)
    }
    try Ratchet(upstreamPath: upstreamPath, runsWholeFile: true).check(outcomes)
  }

  @Test func scriptedIsNotRunYet() throws {
    let upstreamPath = "html5lib-tests/encoding/scripted/tests1.dat"
    let cases = try HTML5LibEncodingCase.cases(in: Ratchet.suites.appending(path: upstreamPath))
    try Ratchet(upstreamPath: upstreamPath).reportNotRunYet(upstreamTotal: cases.count)
  }
}
