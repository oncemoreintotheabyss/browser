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
    ("LOCALHOST/path", "https://LOCALHOST/path"),
    ("example.com:8080/path", "https://example.com:8080/path"),
    ("intranet:8080", "https://intranet:8080"),
    ("192.168.0.1", "https://192.168.0.1"),
    ("[::1]", "https://[::1]"),
    ("[::1]:8080/path", "https://[::1]:8080/path"),
    ("http://intranet/", "http://intranet/"),
    ("about:blank", "about:blank"),
    ("file:///tmp/page.html", "file:///tmp/page.html"),
    ("data:text/html,hello", "data:text/html,hello"),
    ("/tmp/page.html", "file:///tmp/page.html"),
    ("/tmp/my page.html", "file:///tmp/my%20page.html"),
  ])
  func `text that is an address becomes a URL`(text: String, expected: String) {
    let typedAddress = TypedAddress(text: text)

    #expect(typedAddress.url?.absoluteString == expected)
    #expect(typedAddress.searchTerms == nil)
  }

  @Test(arguments: [
    ("two words", "two words"),
    ("  padded words \n", "padded words"),
    ("swift", "swift"),
    ("what is example.com", "what is example.com"),
    ("c++", "c++"),
    ("either/or", "either/or"),
    ("https://", "https://"),
  ])
  func `text that is not an address becomes search terms`(text: String, expected: String) {
    let typedAddress = TypedAddress(text: text)

    #expect(typedAddress.url == nil)
    #expect(typedAddress.searchTerms == expected)
  }

  @Test(arguments: ["", "   ", "\n"])
  func `no text is neither an address nor a search`(text: String) {
    let typedAddress = TypedAddress(text: text)

    #expect(typedAddress.url == nil)
    #expect(typedAddress.searchTerms == nil)
  }
}
