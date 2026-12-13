import Testing
import WebURL

/// The URL parser run on one piece of a URL, as the URL Pattern package calls it.
@Suite struct URLComponentCanonicalizerTests {
  let canonicalizer = URLComponentCanonicalizer()

  @Test func canonicalizesEachPiece() {
    #expect(canonicalizer.scheme("HTTPS") == "https")
    #expect(canonicalizer.username("a b") == "a%20b")
    #expect(canonicalizer.hostname("EXAMPLE.com") == "example.com")
    #expect(canonicalizer.port("443", scheme: "https") == "")
    #expect(canonicalizer.port("8080", scheme: "https") == "8080")
    #expect(canonicalizer.path("/a/../b c") == "/b%20c")
    #expect(canonicalizer.query("a b") == "a%20b")
    #expect(canonicalizer.fragment("a b") == "a%20b")
  }

  @Test func failsWhereTheParserFails() {
    #expect(canonicalizer.scheme("1http") == nil)
    #expect(canonicalizer.hostname("a b") == nil)
    #expect(canonicalizer.port("http", scheme: "") == nil)
  }
}
