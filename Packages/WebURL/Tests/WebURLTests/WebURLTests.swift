import Testing
import WebURL

@Suite struct WebURLTests {
  @Test func parsesTheComponentsOfAnAbsoluteURL() throws {
    let url = try #require(WebURL("HTTPS://user:pass@Example.COM:8443/a/b?q=1#frag"))
    #expect(url.scheme == "https")
    #expect(url.username == "user")
    #expect(url.password == "pass")
    #expect(url.host == .domain("example.com"))
    #expect(url.port == 8443)
    #expect(url.path == .segments(["a", "b"]))
    #expect(url.query == "q=1")
    #expect(url.fragment == "frag")
    #expect(url.serialized == "https://user:pass@example.com:8443/a/b?q=1#frag")
  }

  // The rows of the standard's table of URL components.
  @Test func standardExamples() throws {
    let localhost = try #require(WebURL("https://localhost:8000/search?q=text#hello"))
    #expect(localhost.host == .domain("localhost"))
    #expect(localhost.port == 8000)
    #expect(localhost.path == .segments(["search"]))

    let urn = try #require(WebURL("urn:isbn:9780307476463"))
    #expect(urn.host == nil)
    #expect(urn.path == .opaque("isbn:9780307476463"))
    #expect(urn.hasOpaquePath)

    let file = try #require(WebURL("file:///ada/Analytical%20Engine/README.md"))
    #expect(file.host == .empty)
    #expect(file.path == .segments(["ada", "Analytical%20Engine", "README.md"]))
  }

  @Test func dropsTheDefaultPort() throws {
    #expect(try #require(WebURL("http://example.com:80/")).port == nil)
    #expect(try #require(WebURL("http://example.com:443/")).port == 443)
  }

  @Test func resolvesRelativeReferencesAgainstABase() throws {
    let base = try #require(WebURL("https://example.com/a/b/c?q#f"))
    #expect(WebURL("../d", base: base)?.serialized == "https://example.com/a/d")
    #expect(WebURL("/d", base: base)?.serialized == "https://example.com/d")
    #expect(WebURL("//other.example/d", base: base)?.serialized == "https://other.example/d")
    #expect(WebURL("?x", base: base)?.serialized == "https://example.com/a/b/c?x")
    #expect(WebURL("#x", base: base)?.serialized == "https://example.com/a/b/c?q#x")
    #expect(WebURL("", base: base)?.serialized == "https://example.com/a/b/c?q")
  }

  @Test func failsOnARelativeReferenceWithoutABase() {
    #expect(WebURL("/path") == nil)
    #expect(WebURL("") == nil)
  }

  @Test func stripsWhitespaceAndControls() {
    #expect(WebURL("  \u{1}http://exa\tmple.com/\n ")?.serialized == "http://example.com/")
  }

  @Test func serializesWithoutTheFragment() throws {
    let url = try #require(WebURL("https://example.com/a?b#c"))
    #expect(url.serialized(excludingFragment: true) == "https://example.com/a?b")
    #expect(url.description == "https://example.com/a?b#c")
  }

  @Test func keepsAPathThatLooksLikeAHostApart() throws {
    let url = try #require(WebURL("web+demo:/.//not-a-host/"))
    #expect(url.host == nil)
    #expect(url.path == .segments(["", "not-a-host", ""]))
    #expect(url.serialized == "web+demo:/.//not-a-host/")
  }

  @Test func parsingTheSerializationGivesTheSameURL() throws {
    let inputs = [
      "https://user:pass@example.com:8443/a/b?q=1#frag",
      "file:///C|/Windows/..//x",
      "mailto:someone@example.com?subject=a b#c d",
      "web+demo:/.//not-a-host/",
      "http://[::ffff:1.2.3.4]:81/\u{E9}",
      "data:text/plain,hello world #x",
    ]
    for input in inputs {
      let url = try #require(WebURL(input))
      #expect(WebURL(url.serialized) == url)
    }
  }

  @Test func exposesTheInterfaceAttributes() throws {
    let attributes = try #require(WebURL("https://u:p@example.com:8443/a?b#c")).attributes
    #expect(attributes.href == "https://u:p@example.com:8443/a?b#c")
    #expect(attributes.protocol == "https:")
    #expect(attributes.username == "u")
    #expect(attributes.password == "p")
    #expect(attributes.host == "example.com:8443")
    #expect(attributes.hostname == "example.com")
    #expect(attributes.port == "8443")
    #expect(attributes.pathname == "/a")
    #expect(attributes.search == "?b")
    #expect(attributes.hash == "#c")
  }

  @Test func emptyQueryAndFragmentHaveEmptyAttributes() throws {
    let url = try #require(WebURL("https://example.com/?#"))
    #expect(url.query?.isEmpty == true)
    #expect(url.fragment?.isEmpty == true)
    #expect(url.attributes.search.isEmpty)
    #expect(url.attributes.hash.isEmpty)
    #expect(url.serialized == "https://example.com/?#")
  }
}
