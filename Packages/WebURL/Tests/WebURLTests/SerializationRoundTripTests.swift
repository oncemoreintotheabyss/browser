import Testing
import WebURL

/// The standard's parser and serializer are built so that serializing a URL
/// and parsing the result gives the same URL. Checked over every URL the
/// conformance suite produces.
@Suite struct SerializationRoundTripTests {
  @Test func parsingTheSerializationOfEverySuiteURLGivesTheSameURL() throws {
    let cases = try ConformanceSuite.urlTestCases()
    var checked = 0
    for testCase in cases {
      let base = testCase.base.flatMap { WebURL($0) }
      guard let url = WebURL(testCase.input, base: base) else { continue }
      let reparsed = WebURL(url.serialized)
      #expect(
        reparsed == url, "\(url.serialized) parsed again as \(reparsed?.serialized ?? "failure")")
      checked += 1
    }
    #expect(checked > 500)
  }

  @Test func settersKeepTheURLSerializable() throws {
    var url = try #require(WebURL("https://example.com/a"))
    url.attributes.pathname = "//b/../c"
    url.attributes.search = "?x y"
    url.attributes.hash = "z z"
    url.attributes.host = "[::1]:8080"
    #expect(WebURL(url.serialized) == url)
  }
}
