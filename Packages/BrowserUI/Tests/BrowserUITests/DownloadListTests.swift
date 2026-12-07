import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

/// The downloads every window's tabs have started, for the Downloads window.
@MainActor
struct DownloadListTests {
  let folder = URL(filePath: "/tmp/DownloadListTests", directoryHint: .isDirectory)
  let report = URL(string: "https://example.com/report.pdf")!
  let photo = URL(string: "https://example.com/photo.jpg")!

  @Test
  func `downloads are listed newest first`() {
    let list = DownloadList(folder: folder)

    list.add(FakeDownload(sourceURL: report, fileURL: folder.appending(path: "report.pdf")))
    list.add(FakeDownload(sourceURL: photo, fileURL: folder.appending(path: "photo.jpg")))

    #expect(list.downloads.map(\.sourceURL) == [photo, report])
  }

  @Test
  func `clearing keeps only the downloads still in progress`() {
    let list = DownloadList(folder: folder)
    let finished = FakeDownload(sourceURL: report, fileURL: folder.appending(path: "report.pdf"))
    let running = FakeDownload(sourceURL: photo, fileURL: folder.appending(path: "photo.jpg"))
    finished.state = .finished
    list.add(finished)
    list.add(running)

    list.clear()

    #expect(list.downloads.map(\.sourceURL) == [photo])
  }

  @Test
  func `a tab's page downloads into the list's folder and the list hears of it`() throws {
    let list = DownloadList(folder: folder)
    let page = FakePage()
    _ = BrowserTabViewModel(
      engine: FakeEngine(), page: page, searchProvider: .example, downloads: list)

    page.startDownload(report)

    #expect(list.downloads.map(\.fileURL) == [folder.appending(path: "report.pdf")])
  }

  @Test
  func `after switching engines the new page's downloads are heard too`() throws {
    let list = DownloadList(folder: folder)
    let window = BrowserWindowViewModel(
      engines: [HelloEngine(), FakeEngine()], searchProvider: .example, downloads: list)
    let tab = try #require(window.openTab(loading: report))

    tab.switchEngine(to: FakeEngine())
    let page = try #require(tab.page as? FakePage)
    page.startDownload(photo)

    #expect(list.downloads.map(\.sourceURL) == [photo])
  }
}
