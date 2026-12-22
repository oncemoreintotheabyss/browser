import Testing

/// The URI handling functions (ECMA-262 section 19.2.6).
@Suite struct URITests {
  @Test(arguments: [
    ("encodeURI('http://a.b/c d?e=f&g#h')", "http://a.b/c%20d?e=f&g#h"),
    ("encodeURIComponent('a b/c?d')", "a%20b%2Fc%3Fd"),
    ("encodeURIComponent('\\u00e9\\u20ac\\ud83d\\ude00')", "%C3%A9%E2%82%AC%F0%9F%98%80"),
    ("encodeURIComponent(\"-_.!~*'()\")", "-_.!~*'()"),
    ("try { encodeURI('\\ud800') } catch (error) { error.constructor.name }", "URIError"),
  ])
  func encode(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }

  @Test(arguments: [
    ("decodeURI('%41%2f%23%C3%A9')", "A%2f%23\u{E9}"),
    ("decodeURIComponent('%41%2f%23%C3%A9')", "A/#\u{E9}"),
    ("decodeURIComponent('%F0%9F%98%80').length", "2"),
    ("try { decodeURIComponent('%E0%A4%A') } catch (error) { error.constructor.name }", "URIError"),
    ("try { decodeURIComponent('%C0%80') } catch (error) { error.constructor.name }", "URIError"),
    ("try { decodeURIComponent('%ED%A0%80') } catch (error) { error.name }", "URIError"),
  ])
  func decode(_ source: String, _ expected: String) {
    #expect(evaluate(source) == expected)
  }
}
