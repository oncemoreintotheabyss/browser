import Foundation
import Testing
import TextEncoding

@testable import DocumentLoader

/// html5lib-tests' encoding tests: each document's bytes go through the encoding sniffing
/// algorithm with no transport information and the windows-1252 default, as the files assume.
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
    let outcomes = cases.map { testCase in
      let expected = Encoding(label: testCase.expectedLabel)
      let sniffed = EncodingSniffer().sniff(testCase.data)
      return (name: testCase.name, passed: expected != nil && sniffed.encoding == expected)
    }
    try Ratchet(upstreamPath: upstreamPath).check(outcomes)
  }
}
