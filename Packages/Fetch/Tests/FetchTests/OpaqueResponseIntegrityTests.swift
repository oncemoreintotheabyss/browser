import Testing
import WebURL

@testable import Fetch

@Suite struct OpaqueResponseIntegrityTests {
  @Test func anOpaqueResponseFailsOnlyWhenTheMetadataHasAValidItem() async {
    var request = Request(url: WebURL("https://example.test/script.js")!)
    request.responseTainting = .opaque
    var internalResponse = Response(status: 200)
    internalResponse.body = .bytes(Array("top".utf8))
    let opaque = Response(filtering: internalResponse, as: .opaque)

    request.integrityMetadata = "sha256-... md5-abc"
    #expect(await !Fetcher.checkIntegrity(opaque, for: request).isNetworkError)
    /// SHA-256 of `top`.
    request.integrityMetadata = "sha256-KHIDZcXnR2oBHk9DrAA+5fFiR6JjudYjqoXtMR1zvzk="
    #expect(await Fetcher.checkIntegrity(opaque, for: request).isNetworkError)
  }
}
