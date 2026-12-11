import Foundation
import Testing
import TextEncoding

/// Runs the web-platform-tests encoder tests that were ported by hand into
/// `Tests/Fixtures/WPTEncode/`, one JSON file per upstream test file:
///
///     {
///       "upstream": "encoding/iso-2022-jp-encoder.html",
///       "label": "iso-2022-jp",
///       "cases": [
///         { "name": "upstream's name", "scalars": "FF61", "expected": "1B 24 42 21 23 1B 28 42" }
///       ]
///     }
///
/// `scalars` is the input, `expected` what the "encode" hook returns for it,
/// percent-decoded from upstream's expected URL query, and the optional
/// `decoded` what decoding `expected` gives back, where upstream checks that too.
@Suite struct WPTPortedEncodeTests {
  struct Fixture: Decodable {
    let upstream: String
    let label: String
    let cases: [Case]
  }

  struct Case: Decodable {
    let name: String
    let scalars: String
    let expected: String
    let decoded: String?
  }

  /// Every fixture under `Tests/Fixtures/WPTEncode`, as a path relative to `Tests/Fixtures`.
  static let fixturePaths: [String] = {
    let folder = Fixtures.root.appending(path: "WPTEncode")
    let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)
    let urls = files?.compactMap { $0 as? URL } ?? []
    let prefix = Fixtures.root.path + "/"
    return
      urls
      .filter { $0.pathExtension == "json" }
      .map { String($0.path.dropFirst(prefix.count)) }
      .sorted()
  }()

  @Test func thereAreFixtures() {
    #expect(!Self.fixturePaths.isEmpty)
  }

  @Test(arguments: fixturePaths)
  func ported(path: String) throws {
    let url = Fixtures.root.appending(path: path)
    let fixture = try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
    #expect(path == "WPTEncode/\(fixture.upstream).json")
    let encoding = try #require(Encoding(label: fixture.label))
    let results = fixture.cases.map { testCase in
      ConformanceCaseResult(name: testCase.name, failure: Self.failure(testCase, encoding))
    }
    try ConformanceRatchet(upstream: fixture.upstream).check(results)
  }

  private static func failure(_ testCase: Case, _ encoding: Encoding) -> String? {
    let scalars = testCase.scalars.split(separator: " ").map {
      Unicode.Scalar(UInt32($0, radix: 16)!)!
    }
    let input = String(String.UnicodeScalarView(scalars))
    let encoded = encoding.encode(input)
    let expected = Hexadecimal.bytes(testCase.expected)
    guard encoded == expected else { return "encoded to \(encoded), expected \(expected)" }
    guard let decoded = testCase.decoded else { return nil }
    let actual = Hexadecimal.scalars(encoding.decode(encoded))
    guard actual == Hexadecimal.normalized(decoded) else { return "decoded to \(actual)" }
    return nil
  }
}
