import Foundation
import Testing

@testable import WebKitEngine

/// Fetches made beside WebKit carry the cookies WebKit has for the address.
struct WebKitCookieSessionTests {
  private func cookie(_ name: String, domain: String, path: String = "/") -> HTTPCookie {
    HTTPCookie(properties: [
      .name: name, .value: "1", .domain: domain, .path: path,
    ])!
  }

  @Test
  func `a session made with WebKit's cookies sends those that match`() throws {
    let cookies = [
      cookie("session", domain: "example.com"),
      cookie("other", domain: "example.org"),
      cookie("deep", domain: "example.com", path: "/private"),
    ]

    let configuration = WebKitCookieSession.configuration(with: cookies)
    let storage = try #require(configuration.httpCookieStorage)
    let sent = storage.cookies(for: URL(string: "https://example.com/files/report.pdf")!) ?? []

    #expect(sent.map(\.name) == ["session"])
  }
}
