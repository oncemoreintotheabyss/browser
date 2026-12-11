import Testing
import WebURL

/// Runs upstream's `url-setters-lone-surrogates.any.js`. Each new value holds
/// lone surrogates, which a Swift `String` cannot; decoding its UTF-16 code
/// units turns each into U+FFFD, the same USVString conversion the
/// JavaScript binding applies before the setter runs.
@Suite struct URLSettersLoneSurrogatesConformanceTests {
  struct Case {
    var property: String
    var attribute: WritableKeyPath<WebURL.Attributes, String>
    var newValue: [UInt16]
    var expectedAttribute: String
    var expectedHref: String
  }

  /// `\uDC01\uD802`: a low surrogate, then a high one with no low after it.
  static let loneSurrogates: [UInt16] = [0xDC01, 0xD802]
  static let around = Array("exa".utf16) + loneSurrogates + Array("mple.com".utf16)

  /// Computed, because a key path is not `Sendable`.
  static var cases: [Case] {
    [
      Case(
        property: "pathname", attribute: \.pathname, newValue: loneSurrogates + [0x61],
        expectedAttribute: "/%EF%BF%BD%EF%BF%BDa",
        expectedHref: "http://example.net/%EF%BF%BD%EF%BF%BDa"),
      Case(
        property: "search", attribute: \.search, newValue: loneSurrogates + [0x61],
        expectedAttribute: "?%EF%BF%BD%EF%BF%BDa",
        expectedHref: "http://example.net/?%EF%BF%BD%EF%BF%BDa"),
      Case(
        property: "hash", attribute: \.hash, newValue: loneSurrogates + [0x61],
        expectedAttribute: "#%EF%BF%BD%EF%BF%BDa",
        expectedHref: "http://example.net/#%EF%BF%BD%EF%BF%BDa"),
      Case(
        property: "host", attribute: \.host, newValue: around,
        expectedAttribute: "example.net", expectedHref: "http://example.net/"),
      Case(
        property: "hostname", attribute: \.hostname, newValue: around,
        expectedAttribute: "example.net", expectedHref: "http://example.net/"),
    ]
  }

  @Test func urlSettersLoneSurrogatesAnyJS() throws {
    let results = Self.cases.map { testCase in
      ConformanceRatchet.Result(
        name: "Setting \(testCase.property) to a value with lone surrogates",
        passed: passes(testCase)
      )
    }
    try ConformanceRatchet(upstreamFile: "url-setters-lone-surrogates.any.js").verify(results)
  }

  private func passes(_ testCase: Case) -> Bool {
    guard var url = WebURL("http://example.net/") else { return false }
    url.attributes[keyPath: testCase.attribute] = String(
      decoding: testCase.newValue, as: UTF16.self)
    return url.attributes[keyPath: testCase.attribute] == testCase.expectedAttribute
      && url.attributes.href == testCase.expectedHref
  }
}
