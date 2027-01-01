import DOM
import DisplayList
import DocumentLoader
import Fetch
import Foundation
import Testing
import Typesetting
import WebURL

@testable import SwiftEngine

/// Which pages may use the files on the reader's machine: a local page its own, and a web page
/// none.
@MainActor
@Suite struct LocalSubresourceTests {
  private struct NoNetwork: HTTPNetwork {
    func send(_ request: Request) async throws -> Response {
      throw NetworkError(.cannotFindHost, "no network in this test")
    }
  }

  /// What a page used of the files it names.
  private struct Used: Equatable {
    var script: String?
    var color: String?
    var image: Bool
    var icon: Bool
  }

  /// A folder with a script, a stylesheet, and an image, which the caller removes.
  private func makeFolder() throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appending(
      path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try Data("var secret = 'known';".utf8).write(to: folder.appending(path: "a.js"))
    try Data("html { color: rgb(1, 2, 3); }".utf8).write(to: folder.appending(path: "a.css"))
    try FileManager.default.copyItem(
      at: Fixtures.page("icon-32.png"), to: folder.appending(path: "a.png"))
    return folder
  }

  /// What a page at `url` uses of a local script, stylesheet, image, and icon.
  private func used(byPageAt url: String) async throws -> Used {
    let folder = try makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let base = folder.absoluteString
    let html = """
      <!DOCTYPE html><link rel=stylesheet href="\(base)a.css"><link rel=icon href="\(base)a.png">
      <img src="\(base)a.png"><script src="\(base)a.js"></script><script>
      const root = document.documentElement;
      root.setAttribute("data-script", typeof secret);
      root.setAttribute("data-color", getComputedStyle(root).color);
      </script>
      """
    let transport = FetchTransport(fetcher: Fetcher(network: NoNetwork()))
    let page = SwiftPage(
      fetcher: DocumentFetcher(transport: transport), textMeasurer: FixedWidthTextMeasurer(),
      // Long enough for all the files to land before the page is read, however busy the Mac is.
      stylesheetTimeLimit: .seconds(60))
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    page.load(html: html, baseURL: try #require(URL(string: url)))
    try await wait { page.rendered != nil && !page.isLoading }
    let loaded = try #require(page.live).loaded
    let dom = loaded.tree.dom
    let root = try #require(
      dom.descendants(of: loaded.document).first { dom.localName(of: $0) == "html" })
    return Used(
      script: dom.attribute("data-script", of: root), color: dom.attribute("data-color", of: root),
      image: try !#require(page.rendered).images.isEmpty,
      icon: await IconFetcher(transport: transport).icon(for: loaded) != nil)
  }

  @Test func aWebPageUsesNone() async throws {
    let used = try await used(byPageAt: "https://page.test/")
    #expect(used == Used(script: "undefined", color: "rgb(0, 0, 0)", image: false, icon: false))
  }

  @Test func aLocalPageUsesItsOwn() async throws {
    let used = try await used(byPageAt: "file:///page.html")
    #expect(used == Used(script: "string", color: "rgb(1, 2, 3)", image: true, icon: true))
  }
}
