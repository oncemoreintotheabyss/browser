import DisplayList
import EngineInterface
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// A download link's file is written as it arrives, with progress, and can
/// be cancelled halfway.
@MainActor
@Suite struct SwiftDownloadStreamingTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: HalfwayTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )
  private let folder = FileManager.default.temporaryDirectory
    .appending(
      path: "SwiftDownloadStreamingTests-\(UUID().uuidString)", directoryHint: .isDirectory)

  @Test func progressShowsWhileTheBodyArrivesAndCancelRemovesTheFile() async throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    var started: [any Download] = []
    page.downloadsFolder = folder
    page.downloadStarted = { started.append($0) }
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    page.load(URL(string: FixtureTransport.url("download-link.html").serialized)!)
    try await wait { !page.isLoading && page.rendered != nil }

    page.activateLink(at: Point(x: 5, y: 10))
    try await wait { started.first?.bytesReceived == 10 }
    let download = try #require(started.first)
    #expect(download.expectedBytes == 20)
    #expect(download.state == .inProgress)

    download.cancel()

    #expect(download.state == .cancelled)
    #expect(!FileManager.default.fileExists(atPath: download.fileURL.path(percentEncoded: false)))
  }
}
