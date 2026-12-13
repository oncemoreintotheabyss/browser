import Foundation
import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/request-upload-421.any.js`, ported from its script at
/// commit 81d7e265a21b36ca4e752e6359d2024d8fffba78, against wptserve's
/// `connection-pool/resources/network-partition-key.py`, which counts the requests and
/// connections it sees: a 421 is retried once, on a new connection.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTRequestUpload421Tests {
  @Test func misdirectedRequestIsRetriedOnANewConnection() async throws {
    let server = try #require(WPTServer.current)
    let page = try WPTPage("/fetch/api/basic/request-upload-421.any.html", server: server)
    let origin = page.url.origin.serialized
    let url =
      "/fetch/connection-pool/resources/network-partition-key.py?status=421"
      + "&uuid=\(UUID().uuidString)&partition_id=\(origin)&dispatch=check_partition&addcounter=true"
    let requestInit = WPTRequestInit(method: "POST", body: .text("foobar"))
    let response = await page.fetch(try #require(page.request(url, requestInit)))
    let body = (try? await response.body?.allBytes()) ?? []
    let passed =
      response.status == 421
      && body == Array("ok. Request was sent 2 times. 2 connections were created.".utf8)
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/request-upload-421.any.js")
      .check([
        (
          "Fetch with POST with text body on 421 response should be retried once on new connection.",
          passed
        )
      ])
  }
}
