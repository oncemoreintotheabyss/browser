import EngineInterface
import Foundation
import Testing
import WebKit

@testable import WebKitEngine

/// Which pages may have an icon that is a file on the reader's machine.
@MainActor
struct WebKitLocalIconTests {
  /// The icon of a page at `address` whose only link is to `icon`.
  private func icon(_ icon: URL, ofPageAt address: String) async throws -> PageIcon? {
    let page = WebPage()
    let html = "<!DOCTYPE html><title>Linked</title><link rel=icon href=\"\(icon.absoluteString)\">"
    page.load(html: html, baseURL: try #require(URL(string: address)))
    try await wait { page.title == "Linked" && !page.isLoading }
    return await WebKitIconLoader(webPage: page, session: .shared).load()
  }

  /// A response's status line and headers.
  private nonisolated static func head(
    _ status: String, _ header: String, length: Int = 0
  ) -> Data {
    Data("HTTP/1.1 \(status)\r\n\(header)\r\nContent-Length: \(length)\r\n\r\n".utf8)
  }

  @Test(arguments: ["icon-32.png", "vector.svg"])
  func `a web page's may not`(name: String) async throws {
    let file = Fixture.file(named: name)
    #expect(FileManager.default.fileExists(atPath: file.path()))
    #expect(try await icon(file, ofPageAt: "https://page.test/")?.url == nil)
  }

  @Test
  func `a local page's may`() async throws {
    let file = Fixture.file(named: "icon-32.png")
    #expect(try await icon(file, ofPageAt: "file:///page.html")?.url == file)
  }

  @Test
  func `a redirect does not lead to one`() async throws {
    let file = Fixture.file(named: "icon-32.png")
    let image = try Data(contentsOf: file)
    let server = try IconServer { path in
      switch path {
      case "/image.png":
        Self.head("200 OK", "Content-Type: image/png", length: image.count) + image
      case "/to-image.png":
        Self.head("302 Found", "Location: /image.png")
      case "/to-file.png":
        Self.head("302 Found", "Location: \(file.absoluteString)")
      default: Self.head("404 Not Found", "Cache-Control: no-store")
      }
    }
    let address = try await server.start()
    defer { server.stop() }
    let followed = try await icon(
      address.appending(path: "to-image.png"), ofPageAt: address.absoluteString)
    #expect(followed != nil)
    let local = try await icon(
      address.appending(path: "to-file.png"), ofPageAt: address.absoluteString)
    #expect(local == nil)
  }
}
