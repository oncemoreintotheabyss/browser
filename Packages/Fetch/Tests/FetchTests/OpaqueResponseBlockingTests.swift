import MIMESniffing
import Testing

@testable import Fetch

/// The parts of opaque-response blocking that need no server; `WPTOpaqueResponseBlockingTests`
/// runs the whole check against wptserve.
@Suite struct OpaqueResponseBlockingTests {
  static func response(status: Int = 200, headers: [(String, String)] = []) -> Response {
    var response = Response(status: status)
    for (name, value) in headers { response.headerList.append(name: name, value: value) }
    return response
  }

  @Test(arguments: [
    ("text/javascript", true), ("text/css", true), ("image/svg+xml", true),
    ("application/pdf", false), ("text/csv", false),
  ])
  func decidesByMIMETypeAlone(type: String, isAllowed: Bool) throws {
    let mimeType = try #require(MIMEType(parsing: type))
    #expect(Fetcher.orbDecision(mimeType, Self.response(), nosniff: false) == isAllowed)
  }

  @Test func blocksABlocklistedPartialResponse() throws {
    let mimeType = try #require(MIMEType(parsing: "application/json"))
    #expect(Fetcher.orbDecision(mimeType, Self.response(status: 206), nosniff: false) == false)
    #expect(Fetcher.orbDecision(mimeType, Self.response(), nosniff: false) == nil)
  }

  @Test(arguments: [
    ("bytes 0-99/1010", true), ("bytes 0-99/*", true), ("bytes 10-99/1010", false),
    ("bytes 9-0/10", false), ("0-99/1010", false),
  ])
  func validatesAPartialResponseFromZero(contentRange: String, isValid: Bool) {
    let response = Self.response(status: 206, headers: [("Content-Range", contentRange)])
    #expect(Fetcher.isValidPartialResponse(response) == isValid)
  }

  @Test func decodesByByteOrderMarkThenCharset() {
    #expect(ScriptText.decode([0xFF, 0xFE, 0x61, 0x00], charset: nil) == "a")
    #expect(ScriptText.decode([0x61, 0x00], charset: "utf-16") == "a")
    #expect(ScriptText.decode([0xE9], charset: nil) == "\u{E9}")
  }

  @Test func tellsJSONFromScript() {
    #expect(ScriptText.parsesAsJSON("{\"a\": 1}"))
    #expect(ScriptText.parsesAsJSON("1"))
    #expect(!ScriptText.parsesAsJSON("var a = 1;"))
  }
}
