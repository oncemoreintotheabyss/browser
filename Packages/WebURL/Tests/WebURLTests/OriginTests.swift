import Testing
import WebURL

@Suite struct OriginTests {
  private func origin(_ input: String) throws -> String {
    try #require(WebURL(input)).origin.serialized
  }

  @Test func specialSchemesHaveTupleOrigins() throws {
    #expect(try origin("https://example.com/a?b#c") == "https://example.com")
    #expect(try origin("http://user:pass@example.com:8080/") == "http://example.com:8080")
    #expect(try origin("ws://example.com:80/") == "ws://example.com")
    #expect(try origin("wss://[::1]:444/") == "wss://[::1]:444")
    #expect(try origin("ftp://example.com/") == "ftp://example.com")
  }

  @Test func tupleOriginCarriesTheComponents() throws {
    let url = try #require(WebURL("https://example.com:8443/"))
    guard case .tuple(let scheme, let host, let port) = url.origin else {
      Issue.record("Expected a tuple origin")
      return
    }
    #expect(scheme == "https")
    #expect(host == .domain("example.com"))
    #expect(port == 8443)
  }

  @Test func otherSchemesHaveOpaqueOrigins() throws {
    #expect(try origin("file:///etc/hosts") == "null")
    #expect(try origin("data:text/plain,hello") == "null")
    #expect(try origin("mailto:someone@example.com") == "null")
    #expect(try origin("web+demo://example.com/") == "null")
  }

  // The example from the standard.
  @Test func blobTakesTheOriginOfItsPath() throws {
    let blob = "blob:https://whatwg.org/d0360e2f-caee-469f-9a2f-87d5b0456f6f"
    #expect(try origin(blob) == "https://whatwg.org")
  }

  @Test func blobWithoutAnHTTPPathIsOpaque() throws {
    #expect(try origin("blob:d0360e2f-caee-469f-9a2f-87d5b0456f6f") == "null")
    #expect(try origin("blob:ftp://example.com/") == "null")
    #expect(try origin("blob:file:///etc/hosts") == "null")
    #expect(try origin("blob:blob:https://example.com/") == "null")
  }
}
