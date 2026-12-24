import Foundation
import Testing

@testable import BrowserUI

struct SitePlaceholderSymbolTests {
  @Test(
    "a site is shown by its domain's first letter or digit",
    arguments: [
      ("https://example.com/page", "e.square.fill"),
      ("https://9to5mac.com", "9.square.fill"),
      ("https://EXAMPLE.com", "e.square.fill"),
      ("http://127.0.0.1:8000", "1.square.fill"),
      ("http://localhost", "l.square.fill"),
    ])
  func firstCharacter(address: String, name: String) throws {
    let url = try #require(URL(string: address))
    #expect(SitePlaceholderSymbol(url: url).name == name)
  }

  @Test(
    "a leading www. is skipped, and any other subdomain counts",
    arguments: [
      ("https://www.example.com", "e.square.fill"),
      ("https://WWW.example.com", "e.square.fill"),
      ("https://news.example.com", "n.square.fill"),
      ("https://wwwhatever.com", "w.square.fill"),
    ])
  func subdomains(address: String, name: String) throws {
    let url = try #require(URL(string: address))
    #expect(SitePlaceholderSymbol(url: url).name == name)
  }

  @Test(
    "a page with no letter to show gets a globe",
    arguments: [
      "about:blank",
      "file:///tmp/page.html",
      "http://[::1]/",
      "https://xn--bcher-kva.example",
      "https://www.xn--bcher-kva.example",
    ])
  func globe(address: String) throws {
    let url = try #require(URL(string: address))
    #expect(SitePlaceholderSymbol(url: url).name == "globe")
  }

  @Test("a blank tab gets a globe")
  func noAddress() {
    #expect(SitePlaceholderSymbol(url: nil).name == "globe")
  }
}
