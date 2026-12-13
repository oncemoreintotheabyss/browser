import Foundation
import Testing

@testable import Fetch

/// web-platform-tests' `fetch/api/basic/http-response-code.any.js`, ported from its script at
/// commit 81d7e265a21b36ca4e752e6359d2024d8fffba78, against wptserve's
/// `connection-pool/resources/network-partition-key.py`, which counts the requests and
/// connections it sees.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTHTTPResponseCodeTests {
  @Test func tooEarlyIsNotRetried() async throws {
    let server = try #require(WPTServer.current)
    let page = try WPTPage("/fetch/api/basic/http-response-code.any.html", server: server)
    let origin = page.url.origin.serialized
    let url =
      "/fetch/connection-pool/resources/network-partition-key.py?status=425"
      + "&uuid=\(UUID().uuidString)&partition_id=\(origin)&dispatch=check_partition&addcounter=true"
    let response = await page.fetch(try #require(page.request(url)))
    let body = (try? await response.body?.allBytes()) ?? []
    let passed =
      response.status == 425
      && body == Array("ok. Request was sent 1 times. 1 connections were created.".utf8)
    try Ratchet(upstreamPath: "wpt/fetch/api/basic/http-response-code.any.js")
      .check([("Fetch on 425 response should not be retried for non TLS early data.", passed)])
  }
}
