import EngineInterface
import Foundation
import Testing

@testable import WebKitEngine

/// Links in a WebKit page whose owner follows them itself.
@MainActor
struct WebKitLinkFollowedTests {
  let page = WebKitPage()

  private func click(_ link: String) async {
    _ = await page.callScript("document.getElementById(link).click();", ["link": link])
  }

  private func loadFixture() async throws {
    page.load(Fixture.links.url)
    try await wait { page.title == Fixture.links.title && !page.isLoading }
  }

  @Test
  func `without a handler, the page follows its links`() async throws {
    try await loadFixture()

    await click("plain")

    try await wait { page.title == Fixture.second.title }
  }

  @Test(arguments: ["plain", "new-window"])
  func `a link goes to the handler, and the page stays`(link: String) async throws {
    var followed: [URL] = []
    page.linkFollowed = { followed.append($0) }
    try await loadFixture()

    await click(link)
    try await wait { !followed.isEmpty }

    #expect(followed == [Fixture.second.url])
    #expect(page.currentURL == Fixture.links.url)
    #expect(page.lastNavigationFailure == nil)
  }

  @Test
  func `a link to a place in the page scrolls there, and one to a place elsewhere does not`()
    async throws
  {
    var followed: [URL] = []
    page.linkFollowed = { followed.append($0) }
    try await loadFixture()

    await click("here")
    try await wait { page.currentURL?.fragment() == "place" }
    #expect(followed.isEmpty)
    #expect(await page.callScript("return scrollY > 1000;", [:]) as? Bool == true)

    await click("there")
    try await wait { !followed.isEmpty }
    #expect(followed.map { $0.fragment() } == ["place"])
    #expect(followed.first?.lastPathComponent == "second.html")
  }

  @Test
  func `the links of a page given as HTML go to the handler too`() async throws {
    var followed: [URL] = []
    page.linkFollowed = { followed.append($0) }
    let address = try #require(URL(string: "https://example.test/article"))
    let html = try String(contentsOf: Fixture.links.url, encoding: .utf8)
    page.load(html: html, baseURL: address)
    try await wait { page.title == Fixture.links.title && !page.isLoading }

    await click("here")
    try await wait { page.currentURL?.fragment() == "place" }
    #expect(followed.isEmpty)

    await click("plain")
    try await wait { !followed.isEmpty }
    #expect(followed == [URL(string: "https://example.test/second.html")])
  }

  @Test
  func `a link with a download attribute still downloads`() async throws {
    let folder = FileManager.default.temporaryDirectory
      .appending(path: "WebKitLinkFollowedTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    var followed: [URL] = []
    var started: [any Download] = []
    page.downloadsFolder = folder
    page.downloadStarted = { started.append($0) }
    page.linkFollowed = { followed.append($0) }
    try await loadFixture()

    await click("saved")
    try await wait { started.first?.state == .finished }

    #expect(followed.isEmpty)
  }
}
