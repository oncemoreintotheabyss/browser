import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/request-upload.any.js`, ported from its script at
/// commit 81d7e265a21b36ca4e752e6359d2024d8fffba78, against wptserve's `echo-content.py`:
/// the subtests whose body is not a `ReadableStream`, each body given as the bytes and type
/// "extract a body" makes of it. The stream subtests need the JavaScript binding.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTRequestUploadTests {
  typealias Body = WPTRequestInit.Body

  static let zeros4 = Body(bytes: [0, 0, 0, 0], type: nil)

  /// Each subtest's name and body, which the server echoes. The first is a `PUT`, the rest
  /// `POST`s.
  static let uploads: [(name: String, body: Body)] = [
    ("Fetch with PUT with body", .text("Request's body")),
    ("Fetch with POST with text body", .text("Request's body")),
    (
      "Fetch with POST with URLSearchParams body",
      Body(
        bytes: Array("name=value".utf8), type: "application/x-www-form-urlencoded;charset=UTF-8")
    ),
    ("Fetch with POST with Blob body", Body(bytes: Array("Test".utf8), type: nil)),
    ("Fetch with POST with ArrayBuffer body", zeros4),
    ("Fetch with POST with Uint8Array body", zeros4),
    ("Fetch with POST with Int8Array body", zeros4),
    ("Fetch with POST with Float16Array body", zeros4),
    ("Fetch with POST with Float32Array body", zeros4),
    (
      "Fetch with POST with Float64Array body",
      Body(bytes: [UInt8](repeating: 0, count: 8), type: nil)
    ),
    ("Fetch with POST with DataView body", zeros4),
    (
      "Fetch with POST with Blob body with mime type",
      Body(bytes: Array("Test".utf8), type: "text/maybe")
    ),
  ]

  @Test func requestUpload() async throws {
    let server = try #require(WPTServer.current)
    let page = try WPTPage("/fetch/api/basic/request-upload.any.html", server: server)
    var outcomes: [(name: String, passed: Bool)] = []
    for upload in Self.uploads {
      let method = upload.name.hasPrefix("Fetch with PUT") ? "PUT" : "POST"
      let requestInit = WPTRequestInit(method: method, body: upload.body)
      let request = try #require(page.request("../resources/echo-content.py", requestInit))
      let response = await page.fetch(request)
      let echoed = (try? await response.body?.allBytes()) ?? []
      outcomes.append((upload.name, !response.isNetworkError && echoed == upload.body.bytes))
    }
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/request-upload.any.js").check(outcomes)
  }
}
