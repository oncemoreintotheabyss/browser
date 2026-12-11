import DisplayList
import EngineInterface
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// A navigation to an image shows the image, in a document made to hold it, rather than
/// saving it as a download.
///
/// https://html.spec.whatwg.org/multipage/document-lifecycle.html#read-media
@MainActor
@Suite struct ImageDocumentTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  init() {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
  }

  private func url(_ name: String) -> URL {
    URL(string: FixtureTransport.url(name).serialized)!
  }

  @Test func anImageIsShownInsteadOfDownloaded() async throws {
    var started: [any Download] = []
    page.downloadStarted = { started.append($0) }

    page.load(url("colors-4x2.png"))
    try await wait { !page.isLoading }

    #expect(started.isEmpty)
    #expect(page.lastNavigationFailure == nil)
    #expect(page.currentURL == url("colors-4x2.png"))
    #expect(page.title == "colors-4x2.png")
    #expect(page.rendered?.images.count == 1)
  }

  @Test func aResponseThatIsNotAnImageItCanShowIsStillDownloaded() async throws {
    let folder = FileManager.default.temporaryDirectory
      .appending(path: "ImageDocumentTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    var started: [any Download] = []
    page.downloadsFolder = folder
    page.downloadStarted = { started.append($0) }

    page.load(url("plain.txt"))
    try await wait { started.first?.state == .finished }

    #expect(started.count == 1)
  }
}
