import EngineInterface
import Foundation
import Testing
import WebKitEngine

/// A WebKit page saves what it cannot show as a download.
@MainActor
struct WebKitDownloadTests {
  @Test
  func `a file WebKit cannot show is downloaded to the page's folder`() async throws {
    let folder = FileManager.default.temporaryDirectory
      .appending(path: "WebKitDownloadTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let page = WebKitEngine().makePage()
    var started: [any Download] = []
    page.downloadsFolder = folder
    page.downloadStarted = { started.append($0) }
    let source = Fixture.file(named: "sample.bin")

    page.load(source)
    try await wait { started.first?.state == .finished }

    let download = try #require(started.first)
    #expect(download.sourceURL == source)
    #expect(download.fileURL == folder.appending(path: "sample.bin"))
    #expect(try Data(contentsOf: download.fileURL) == (try Data(contentsOf: source)))
    #expect(download.bytesReceived == 1024)
    #expect(page.lastNavigationFailure == nil)
  }
}
