import EngineInterface
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// A Swift page saves a response it cannot show as a download.
@MainActor
@Suite struct SwiftDownloadTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  private func url(_ name: String) -> URL {
    URL(string: FixtureTransport.url(name).serialized)!
  }

  @Test func aResponseOfATypeNotShownIsSavedInTheDownloadsFolder() async throws {
    let folder = FileManager.default.temporaryDirectory
      .appending(path: "SwiftDownloadTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    var started: [any Download] = []
    page.downloadsFolder = folder
    page.downloadStarted = { started.append($0) }
    try await loadFirstPage()

    page.load(url("archive.bin"))
    try await wait { started.first?.state == .finished }

    let download = try #require(started.first)
    let expected = try Data(contentsOf: Fixtures.page("archive.bin"))
    #expect(download.fileURL == folder.appending(path: "archive.bin"))
    #expect(try Data(contentsOf: download.fileURL) == expected)
    #expect(download.bytesReceived == Int64(expected.count))
    #expect(page.lastNavigationFailure == nil)
    #expect(page.currentURL == url("first.html"))
    #expect(!page.isLoading)
  }

  private func loadFirstPage() async throws {
    page.load(url("first.html"))
    try await wait { !page.isLoading }
  }
}
