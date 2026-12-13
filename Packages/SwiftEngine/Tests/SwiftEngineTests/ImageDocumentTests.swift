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
    #expect(page.title == "4×2 colors-4x2.png")
    #expect(page.rendered?.images.count == 1)
  }

  /// Where the image is drawn, once it is in.
  private func imageRectangle() async throws -> Rectangle? {
    try await wait { page.rendered?.images.count == 1 }
    return page.rendered?.displayList.commands.lazy.compactMap { command -> Rectangle? in
      guard case .drawImage(_, _, let destination) = command else { return nil }
      return destination
    }.first
  }

  @Test func aSmallImageIsCenteredAlongTheTopWithNoMargin() async throws {
    page.load(url("colors-4x2.png"))

    let drawn = try await imageRectangle()

    #expect(drawn == Rectangle(left: 398, top: 0, width: 4, height: 2))
  }

  @Test func anImageBiggerThanTheWindowIsScaledDownToFit() async throws {
    page.load(url("tall-1200x1800.png"))

    let drawn = try await imageRectangle()

    #expect(drawn == Rectangle(left: 200, top: 0, width: 400, height: 600))
  }

  @Test func anImageIsScaledDownAgainWhenTheWindowShrinks() async throws {
    page.load(url("tall-1200x1800.png"))
    _ = try await imageRectangle()

    page.viewportDidChange(to: Size(width: 400, height: 300), scale: 1)
    try await wait { page.rendered?.contentSize.width == 400 }
    let drawn = try await imageRectangle()

    #expect(drawn == Rectangle(left: 100, top: 0, width: 200, height: 300))
  }

  @Test func aResponseThatIsNotAnImageItCanShowIsStillDownloaded() async throws {
    let folder = FileManager.default.temporaryDirectory
      .appending(path: "ImageDocumentTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    var started: [any Download] = []
    page.downloadsFolder = folder
    page.downloadStarted = { started.append($0) }

    page.load(url("archive.bin"))
    try await wait { started.first?.state == .finished }

    #expect(started.count == 1)
  }
}
