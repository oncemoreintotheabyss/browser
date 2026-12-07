import DisplayList
import EngineInterface
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// Attachments and download links are saved, not shown.
@MainActor
@Suite struct SwiftDownloadRequestTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )
  private let folder = FileManager.default.temporaryDirectory
    .appending(path: "SwiftDownloadRequestTests-\(UUID().uuidString)", directoryHint: .isDirectory)

  private func url(_ name: String) -> URL {
    URL(string: FixtureTransport.url(name).serialized)!
  }

  private func startCollecting() throws -> () -> [any Download] {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    var started: [any Download] = []
    page.downloadsFolder = folder
    page.downloadStarted = { started.append($0) }
    return { started }
  }

  @Test func anAttachmentIsSavedUnderItsDispositionName() async throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let started = try startCollecting()

    page.load(url("report.attachment.html"))
    try await wait { started().first?.state == .finished }

    #expect(started().first?.fileURL == folder.appending(path: "saved.html"))
    #expect(page.currentURL == nil)
  }

  @Test func aLinkWithADownloadAttributeIsSavedUnderThatName() async throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let started = try startCollecting()
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    page.load(url("download-link.html"))
    try await wait { !page.isLoading && page.rendered != nil }

    page.activateLink(at: Point(x: 5, y: 10))
    try await wait { started().first?.state == .finished }

    #expect(started().first?.fileURL == folder.appending(path: "copy of first.html"))
    #expect(page.currentURL == url("download-link.html"))
  }
}
