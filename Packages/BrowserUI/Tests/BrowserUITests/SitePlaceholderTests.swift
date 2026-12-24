import Foundation
import Testing

@testable import BrowserUI

struct SitePlaceholderTests {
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
    #expect(SitePlaceholder(url: url) == .symbol(name))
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
    #expect(SitePlaceholder(url: url) == .symbol(name))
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
    #expect(SitePlaceholder(url: url) == .symbol(name))
  }

  @Test(
    "an address directly of a file is shown by the file's kind, wherever it is",
    arguments: [
      "https://example.com/photo.jpg",
      "http://localhost:3000/photo.jpg",
      "file:///tmp/photo.jpg",
    ])
  func file(address: String) throws {
    let url = try #require(URL(string: address))
    #expect(SitePlaceholder(url: url) == .symbol("photo"))
  }

  @Test(
    "an international domain is shown by its own first character, encoded or not",
    arguments: [
      ("https://xn--bcher-kva.example", SitePlaceholder.symbol("b.square.fill")),
      ("https://bücher.example", .symbol("b.square.fill")),
      ("https://xn--lan-9la.example", .letter("É")),
      ("https://élan.example", .letter("É")),
      ("https://xn--r8jz45g.jp", .letter("例")),
      ("https://www.xn--r8jz45g.jp", .letter("例")),
    ])
  func internationalDomain(address: String, placeholder: SitePlaceholder) throws {
    let url = try #require(URL(string: address))
    #expect(SitePlaceholder(url: url) == placeholder)
  }

  @Test(
    "an emoji domain is shown by its emoji, in color",
    arguments: [
      ("https://xn--ls8h.la", "💩"),
      ("https://💩.la", "💩"),
      // Plain text unless its color form is asked for.
      ("https://xn--n3h.net", "\u{2603}\u{FE0F}"),
    ])
  func emojiDomain(address: String, emoji: String) throws {
    let url = try #require(URL(string: address))
    #expect(SitePlaceholder(url: url) == .emoji(emoji))
  }

  @Test("a domain that cannot be decoded gets a question mark")
  func undecodableDomain() throws {
    let url = try #require(URL(string: "https://xn--.example"))
    #expect(SitePlaceholder(url: url) == .symbol("questionmark.square.fill"))
  }

  @Test("a blank tab gets a dashed square")
  func blankTab() {
    #expect(SitePlaceholder(url: nil) == .symbol("square.dashed"))
  }

  @Test("a page that failed to load gets a struck-through square")
  func failedPage() {
    #expect(SitePlaceholder(url: nil, hasFailed: true) == .symbol("square.slash"))
  }
}
