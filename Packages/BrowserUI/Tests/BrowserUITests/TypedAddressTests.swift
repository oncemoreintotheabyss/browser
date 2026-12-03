import Testing

@testable import BrowserUI

struct TypedAddressTests {
  @Test(arguments: [
    ("https://example.com/", "https://example.com/"),
    ("http://example.com/path?query=1#fragment", "http://example.com/path?query=1#fragment"),
    ("example.com", "https://example.com"),
    ("example.com/path", "https://example.com/path"),
    ("  example.com\n", "https://example.com"),
    ("localhost", "https://localhost"),
    ("localhost:3000", "https://localhost:3000"),
    ("example.com:8080/path", "https://example.com:8080/path"),
    ("about:blank", "about:blank"),
    ("file:///tmp/page.html", "file:///tmp/page.html"),
    ("data:text/html,hello", "data:text/html,hello"),
  ])
  func `text that is an address becomes a URL`(text: String, expected: String) {
    #expect(TypedAddress(text: text).url?.absoluteString == expected)
  }

  @Test(arguments: ["", "   ", "two words", "https://"])
  func `text that is not an address has no URL`(text: String) {
    #expect(TypedAddress(text: text).url == nil)
  }
}
