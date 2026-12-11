import Testing
import WebURL

/// Runs upstream's `url-tojson.any.js`: `URL`'s `toJSON()` is its `href`.
@Suite struct URLToJSONConformanceTests {
  @Test func urlToJSONAnyJS() throws {
    let href = WebURL("https://example.com/")?.attributes.href
    // The subtest has no name; testharness names it after the file.
    let results = [
      ConformanceRatchet.Result(name: "url-tojson", passed: href == "https://example.com/")
    ]
    try ConformanceRatchet(upstreamFile: "url-tojson.any.js").verify(results)
  }
}
