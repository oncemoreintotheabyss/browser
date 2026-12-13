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

  /// The objects of a JSON array that mixes them with strings (section headings).
  static func cases<Case: Decodable>(_: Case.Type, in upstreamPath: String) throws -> [Case] {
    let url = Ratchet.suites.appending(path: upstreamPath)
    try #require(
      FileManager.default.fileExists(atPath: url.path()),
      "Suites/wpt is missing: run script/bootstrap"
    )
    let elements = try JSONDecoder().decode([Element<Case>].self, from: Data(contentsOf: url))
    return elements.compactMap(\.value)
  }

  enum Element<Case: Decodable>: Decodable {
    case heading
    case value(Case)

    var value: Case? {
      if case .value(let value) = self { return value }
      return nil
    }

    init(from decoder: any Decoder) throws {
      let container = try decoder.singleValueContainer()
      self = (try? container.decode(Case.self)).map(Self.value) ?? .heading
    }
  }

  @Test(arguments: ["mime-types.json", "generated-mime-types.json"])
  func parsing(fileName: String) throws {
    let upstreamPath = "wpt/mimesniff/mime-types/resources/\(fileName)"
    let cases = try Self.cases(ParsingCase.self, in: upstreamPath)
    #expect(!cases.isEmpty)
    let outcomes = cases.map { testCase in
      let mimeType = MIMEType(parsing: testCase.input)
      let legacyEncoding = mimeType?["charset"].flatMap { Encoding(label: $0) }
      let passed =
        mimeType?.serialized == testCase.output && legacyEncoding?.name == testCase.encoding
      return (name: Self.escaped(testCase.input), passed: passed)
    }
    try Ratchet(upstreamPath: upstreamPath, runsWholeFile: true).check(outcomes)
  }

  @Test func extraction() throws {
    let upstreamPath = "wpt/fetch/content-type/resources/content-types.json"
    let cases = try Self.cases(ExtractionCase.self, in: upstreamPath)
    #expect(!cases.isEmpty)
    let outcomes = cases.map { testCase in
      // A header list's "get" joins the values of every header with the name by ", ".
      let headerValue = testCase.contentType.joined(separator: ", ")
      let mimeType = MIMEType.extract(fromContentType: headerValue)
      return (
        name: Self.escaped(testCase.contentType.joined(separator: " | ")),
        passed: mimeType?.serialized == testCase.mimeType
      )
    }
    // Fetch reports these cases, under the `response.window.js` that reads them.
    try Ratchet(upstreamPath: upstreamPath, isReported: false).check(outcomes)
  }

  @Test func readsTheEssenceAndParameters() throws {
    let mimeType = try #require(MIMEType(parsing: " Text/HTML ; Charset=\"Shift_JIS\";x=y"))

    #expect(mimeType.essence == "text/html")
    #expect(mimeType.isHTML)
    #expect(mimeType["charset"] == "Shift_JIS")
    #expect(mimeType["CHARSET"] == "Shift_JIS")
    #expect(mimeType.parameters.map(\.name) == ["charset", "x"])
  }

  /// One line per case: control characters and non-ASCII written as `\u{…}`.
  static func escaped(_ text: String) -> String {
    text.unicodeScalars.map { scalar in
      (0x20...0x7E).contains(scalar.value)
        ? String(scalar) : "\\u{\(String(scalar.value, radix: 16, uppercase: true))}"
    }.joined()
  }
}
