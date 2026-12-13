import ConformanceRunner
import Foundation
import Testing
import TextEncoding

@testable import MIMESniffing

/// web-platform-tests' MIME type data files, used as they are: `mime-types.json` and
/// `generated-mime-types.json` for "parse a MIME type" and "serialize a MIME type", and
/// `content-types.json` for Fetch's "extract a MIME type" over several `Content-Type` headers.
@Suite struct MIMETypeTests {
  struct ParsingCase: Decodable {
    var input: String
    var output: String?
    var encoding: String?
  }

  struct ExtractionCase: Decodable {
    var contentType: [String]
    var encoding: String?
    var mimeType: String?
  }

  static func parsingFile(_ fileName: String) -> JSONDataFile<ParsingCase> {
    WPTConformance.dataFile(at: "mimesniff/mime-types/resources/\(fileName)") { testCase in
      CaseID.oneLine(testCase.input)
    }
  }

  @Test(arguments: ["mime-types.json", "generated-mime-types.json"])
  func parsing(fileName: String) async throws {
    let path = "mimesniff/mime-types/resources/\(fileName)"
    try await WPTConformance.ratchet(path).run(Self.parsingFile(fileName)) { testCase in
      let mimeType = MIMEType(parsing: testCase.input.input)
      let legacyEncoding = mimeType?["charset"].flatMap { Encoding(label: $0) }
      return .comparing(
        expected: Self.parsed(testCase.input.output, encoding: testCase.input.encoding),
        actual: Self.parsed(mimeType?.serialized, encoding: legacyEncoding?.name)
      )
    }
  }

  /// A parse result as one line: the serialized type, or failure, and its legacy encoding.
  static func parsed(_ serialized: String?, encoding: String?) -> String {
    "\(serialized ?? "(failure)"), encoding \(encoding ?? "(none)")"
  }

  @Test func extraction() async throws {
    let path = "fetch/content-type/resources/content-types.json"
    let file: JSONDataFile<ExtractionCase> = WPTConformance.dataFile(at: path) { testCase in
      CaseID.oneLine(testCase.contentType.joined(separator: " | "))
    }
    // Fetch reports these cases, under the `response.window.js` that reads them.
    var ratchet = WPTConformance.ratchet(path)
    ratchet.isReported = false
    try await ratchet.run(file) { testCase in
      // A header list's "get" joins the values of every header with the name by ", ".
      let headerValue = testCase.input.contentType.joined(separator: ", ")
      let mimeType = MIMEType.extract(fromContentType: headerValue)
      return .comparing(expected: testCase.input.mimeType, actual: mimeType?.serialized)
    }
  }

  @Test func readsTheEssenceAndParameters() throws {
    let mimeType = try #require(MIMEType(parsing: " Text/HTML ; Charset=\"Shift_JIS\";x=y"))

    #expect(mimeType.essence == "text/html")
    #expect(mimeType.isHTML)
    #expect(mimeType["charset"] == "Shift_JIS")
    #expect(mimeType["CHARSET"] == "Shift_JIS")
    #expect(mimeType.parameters.map(\.name) == ["charset", "x"])
  }
}
