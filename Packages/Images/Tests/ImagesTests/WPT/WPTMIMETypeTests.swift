import Foundation
import Testing

@testable import Images

/// web-platform-tests' MIME type data, at the commit `script/bootstrap` pins.
/// The parser here keeps only the essence, so a case passes when the essence
/// of the expected serialization (everything before the first ";") is what
/// was parsed, or both are failure.
@Suite struct WPTMIMETypeTests {
  @Test(arguments: [
    "mimesniff/mime-types/resources/mime-types.json",
    "mimesniff/mime-types/resources/generated-mime-types.json",
  ])
  func essences(_ upstream: String) throws {
    let cases = try Self.objects(in: upstream)
    #expect(!cases.isEmpty)
    let results = cases.map { testCase in
      let input = testCase["input"] as? String ?? ""
      let expected = (testCase["output"] as? String).map { String($0.prefix { $0 != ";" }) }
      let actual = MIMEType(parsing: input)?.essence
      let failure =
        actual == expected ? nil : "expected \(expected ?? "failure"), got \(actual ?? "failure")"
      return (name: Self.escaped(input), failure: failure)
    }
    try ConformanceRatchet(upstream: upstream).check(results)
  }

  /// `mime-groups.json`, for the two groups this package uses.
  @Test func groups() throws {
    let upstream = "mimesniff/mime-types/resources/mime-groups.json"
    let cases = try Self.objects(in: upstream)
    #expect(!cases.isEmpty)
    let results = cases.map { testCase in
      let input = testCase["input"] as? String ?? ""
      let groups = testCase["groups"] as? [String] ?? []
      let mimeType = MIMEType(parsing: input)
      let image = mimeType?.isImage == true
      let xml = mimeType?.isXML == true
      let correct = image == groups.contains("image") && xml == groups.contains("XML")
      return (
        name: input, failure: correct ? nil : "image \(image), XML \(xml), expected \(groups)"
      )
    }
    try ConformanceRatchet(upstream: upstream).check(results)
  }

  /// The objects in an upstream JSON array; its strings are comments.
  private static func objects(in upstream: String) throws -> [[String: Any]] {
    let json = try JSONSerialization.jsonObject(with: Fixtures.wptData(upstream))
    let array = try #require(json as? [Any])
    return array.compactMap { $0 as? [String: Any] }
  }

  /// A case name on one line: control characters as `\u{...}`.
  private static func escaped(_ string: String) -> String {
    string.unicodeScalars.map { scalar in
      scalar.properties.generalCategory == .control
        ? "\\u{\(String(scalar.value, radix: 16))}" : String(scalar)
    }.joined()
  }
}
