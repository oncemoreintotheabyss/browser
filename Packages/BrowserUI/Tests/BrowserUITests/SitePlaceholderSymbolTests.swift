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
      ("https://1.1.1.1.example.com", "1.square.fill"),
      ("https://localhost.example.com", "l.square.fill"),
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
    "an address with no domain is shown by its kind",
    arguments: [
      ("about:blank", "square.dashed"),
      ("data:text/html,hello", "app.grid.2x2"),
      ("file:///tmp/page.html", "document.fill"),
      ("http://localhost:3000", "house.fill"),
      ("http://127.0.0.1:8000", "globe"),
      ("http://[::1]/", "network"),
      ("blob:https://example.com/1", "globe"),
    ])
  func addressKinds(address: String, name: String) throws {
    let url = try #require(URL(string: address))
    #expect(SitePlaceholderSymbol(url: url).name == name)
  }

  @Test(
    "an international domain gets a question mark",
    arguments: [
      "https://xn--bcher-kva.example",
      "https://www.xn--bcher-kva.example",
      "https://例え.jp",
    ])
  func internationalDomain(address: String) throws {
    let url = try #require(URL(string: address))
    #expect(SitePlaceholderSymbol(url: url).name == "questionmark.square.fill")
  }

  @Test("a blank tab gets a dashed square")
  func blankTab() {
    #expect(SitePlaceholderSymbol(url: nil).name == "square.dashed")
  }

  @Test("a page that failed to load gets a struck-through square")
  func failedPage() {
    #expect(SitePlaceholderSymbol(url: nil, hasFailed: true).name == "square.slash")
  }
}
