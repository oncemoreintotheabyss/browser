import MIMESniffing
import Testing

@testable import Fetch
@testable import FetchTestSupport

/// The parts of opaque-response blocking that need no server; `WPTFetchClassesTests` runs the
/// whole check against wptserve, in web-platform-tests' `fetch/orb/tentative/` pages.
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

  /// A body without a length that never ends, as `infinite-slow-response.py` sends.
  static func endlessResponse(_ first: String, type: String) -> Response {
    var response = Self.response(headers: [("Content-Type", type)])
    let (stream, continuation) = AsyncThrowingStream<[UInt8], any Error>.makeStream()
    continuation.yield(Array(first.utf8))
    response.body = .stream(stream)
    return response
  }

  @Test(.timeLimit(.minutes(1)))
  func judgesABodyWithoutALengthByItsStart() async {
    let fetcher = Fetcher(network: FixtureNetwork())
    let dots = Self.endlessResponse(String(repeating: ".", count: 2048), type: "text/plain")
    let html = Self.endlessResponse(
      "<!DOCTYPE html><p>" + String(repeating: ".", count: 2048), type: "text/plain")
    let json = Self.endlessResponse(
      "{\"a\": \"" + String(repeating: ".", count: 2048), type: "text/plain")
    let binary = Self.endlessResponse(
      "\u{0}\u{1}\u{0}\u{0}" + String(repeating: ".", count: 2048), type: "font/ttf")

    #expect(!(await fetcher.applyingOpaqueResponseBlocking(dots)).isNetworkError)
    #expect(await fetcher.applyingOpaqueResponseBlocking(html).isNetworkError)
    #expect(await fetcher.applyingOpaqueResponseBlocking(json).isNetworkError)
    #expect(await fetcher.applyingOpaqueResponseBlocking(binary).isNetworkError)
  }

  @Test func decodesByByteOrderMarkThenCharset() {
    #expect(ScriptText.decode([0xFF, 0xFE, 0x61, 0x00], charset: nil) == "a")
    #expect(ScriptText.decode([0x61, 0x00], charset: "utf-16") == "a")
    #expect(ScriptText.decode([0xE9], charset: nil) == "\u{FFFD}")
    #expect(ScriptText.decode([0xE9], charset: "windows-1252") == "\u{E9}")
    #expect(ScriptText.decode([0x82, 0xA0], charset: "shift_jis") == "\u{3042}")
  }

  @Test func tellsJSONFromScript() {
    #expect(ScriptText.parsesAsJSON("{\"a\": 1}"))
    #expect(ScriptText.parsesAsJSON("1"))
    #expect(!ScriptText.parsesAsJSON("var a = 1;"))
  }
}
