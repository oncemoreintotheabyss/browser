import DisplayList
import EngineInterface
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// Links in a Swift page whose owner follows them itself. The fixture's links are 20 pixels
/// apart.
@MainActor
@Suite struct SwiftPageLinkFollowedTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  init() async throws {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    page.load(url("links.html"))
    try await wait { !page.isLoading && page.rendered != nil }
  }

  private func url(_ name: String) -> URL {
    URL(string: FixtureTransport.url(name).serialized)!
  }

  private func click(line: Int) {
    page.activateLink(at: Point(x: 5, y: Double(line) * 20 + 10))
  }

  @Test(arguments: [0, 1])
  func aLinkGoesToTheHandlerAndThePageStays(line: Int) {
    var followed: [URL] = []
    page.linkFollowed = { followed.append($0) }

    click(line: line)

    #expect(followed == [url("second.html")])
    #expect(!page.isLoading)
    #expect(page.currentURL == url("links.html"))
  }

  @Test func aLinkToAPlaceInThePageScrollsThereAndOneElsewhereDoesNot() {
    var followed: [URL] = []
    page.linkFollowed = { followed.append($0) }

    click(line: 2)
    #expect(followed.isEmpty)
    #expect(page.scrollPosition > 1000)

    click(line: 3)
    #expect(followed == [url("second.html#place")])
  }

  @Test func aLinkWithADownloadAttributeStillDownloads() async throws {
    let folder = FileManager.default.temporaryDirectory
      .appending(
        path: "SwiftPageLinkFollowedTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    var followed: [URL] = []
    var started: [any Download] = []
    page.downloadsFolder = folder
    page.downloadStarted = { started.append($0) }
    page.linkFollowed = { followed.append($0) }

    click(line: 4)
    try await wait { started.first?.state == .finished }

    #expect(followed.isEmpty)
  }
}
