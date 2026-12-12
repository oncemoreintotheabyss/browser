import Testing
import TextEncoding
import WebURL

@Suite struct QueryEncodingTests {
  @Test func encodesASpecialURLsQueryInTheGivenEncoding() throws {
    let encoding = TextEncodingQueryEncoding(encoding: .windows1252)
    let url = try #require(WebURL("http://example.com/?\u{2020}", queryEncoding: encoding))
    #expect(url.query == "%86")
  }

  @Test func writesAScalarValueTheEncodingLacksAsAPercentEncodedReference() throws {
    let encoding = TextEncodingQueryEncoding(encoding: .windows1252)
    let url = try #require(WebURL("http://example.com/?\u{2212}&", queryEncoding: encoding))
    #expect(url.query == "%26%238722%3B&")
  }

  @Test func encodesTheQueryOfARelativeReference() throws {
    let base = try #require(WebURL("https://example.com/a"))
    let encoding = TextEncodingQueryEncoding(encoding: .eucKR)
    let url = try #require(WebURL("?\u{2020}", base: base, queryEncoding: encoding))
    #expect(url.query == "%A2%D3")
  }

  @Test func keepsUTF8ForTheFragment() throws {
    let encoding = TextEncodingQueryEncoding(encoding: .windows1252)
    let url = try #require(WebURL("http://example.com/#\u{2020}", queryEncoding: encoding))
    #expect(url.fragment == "%E2%80%A0")
  }

  @Test func keepsUTF8ForANonSpecialURL() throws {
    let encoding = TextEncodingQueryEncoding(encoding: .windows1252)
    let url = try #require(WebURL("example:/?\u{2020}", queryEncoding: encoding))
    #expect(url.query == "%E2%80%A0")
  }

  @Test(arguments: ["ws", "wss"])
  func keepsUTF8ForWebSocketURLs(scheme: String) throws {
    let encoding = TextEncodingQueryEncoding(encoding: .windows1252)
    let url = try #require(WebURL("\(scheme)://example.com/?\u{2020}", queryEncoding: encoding))
    #expect(url.query == "%E2%80%A0")
  }
}
