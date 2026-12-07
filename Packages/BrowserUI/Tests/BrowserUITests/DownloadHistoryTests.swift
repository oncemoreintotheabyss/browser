import BrowserData
import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

/// The Downloads list kept between launches.
@MainActor
struct DownloadHistoryTests {
  let store = InMemoryBrowserDataStore()
  let folder = URL(filePath: "/tmp/DownloadHistoryTests", directoryHint: .isDirectory)
  let report = URL(string: "https://example.com/report.pdf")!

  @Test
  func `a download that finishes is saved, and comes back after a relaunch`() async throws {
    let list = DownloadList(folder: folder, store: store)
    let download = FakeDownload(sourceURL: report, fileURL: folder.appending(path: "report.pdf"))
    list.add(download)

    download.bytesReceived = 1_000
    download.state = .finished
    #expect(await eventually { try await store.downloads().count == 1 })

    let relaunched = DownloadList(folder: folder, store: store)
    await relaunched.load()
    let restored = try #require(relaunched.downloads.first)
    #expect(restored.sourceURL == report)
    #expect(restored.state == .finished)
    #expect(restored.bytesReceived == 1_000)
  }

  @Test
  func `a failed download comes back failed, and clearing forgets them all`() async throws {
    try await store.saveDownload(
      DownloadRecord(
        sourceURL: report, fileURL: folder.appending(path: "report.pdf"), byteCount: 0,
        failure: "No network.", endedAt: .now))
    let list = DownloadList(folder: folder, store: store)
    await list.load()
    #expect(list.downloads.first?.state == .failed("No network."))

    list.clear()

    #expect(list.downloads.isEmpty)
    #expect(await eventually { try await store.downloads().isEmpty })
  }
}
