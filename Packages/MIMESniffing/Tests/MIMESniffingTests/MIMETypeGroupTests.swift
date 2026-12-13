import ConformanceRunner
import Testing

@testable import MIMESniffing

/// web-platform-tests' `mime-groups.json`, used as it is: the groups each MIME type belongs to.
@Suite struct MIMETypeGroupTests {
  struct GroupCase: Decodable {
    var input: String
    var groups: [String]
  }

  @Test func groups() async throws {
    let path = "mimesniff/mime-types/resources/mime-groups.json"
    let file: JSONDataFile<GroupCase> = WPTConformance.dataFile(at: path) { testCase in
      CaseID.oneLine(testCase.input)
    }
    try await WPTConformance.ratchet(path).run(file) { testCase in
      let groups = MIMEType(parsing: testCase.input.input).map(Self.groups(of:)) ?? []
      return .comparing(expected: testCase.input.groups, actual: groups)
    }
  }

  @Test func matchesJavaScriptEssencesIgnoringASCIICase() {
    #expect(MIMEType.isJavaScriptEssenceMatch("Text/JavaScript"))
    #expect(!MIMEType.isJavaScriptEssenceMatch("text/javascript;charset=utf-8"))
    #expect(!MIMEType.isJavaScriptEssenceMatch("text/javascript2.0"))
  }

  /// The groups `mimeType` belongs to, named and ordered as upstream lists them.
  static func groups(of mimeType: MIMEType) -> [String] {
    let membership: [(name: String, isMember: Bool)] = [
      ("image", mimeType.isImage),
      ("audio or video", mimeType.isAudioOrVideo),
      ("font", mimeType.isFont),
      ("ZIP-based", mimeType.isZIPBased),
      ("archive", mimeType.isArchive),
      ("XML", mimeType.isXML),
      ("HTML", mimeType.isHTML),
      ("scriptable", mimeType.isScriptable),
      ("JavaScript", mimeType.isJavaScript),
      ("JSON", mimeType.isJSON),
    ]
    return membership.filter(\.isMember).map(\.name)
  }
}
