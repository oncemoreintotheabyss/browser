import EngineInterface
import Foundation
import Observation
import Testing

/// Downloads reach the app through the page that started them.
@MainActor
struct DownloadTests {
  let url = URL(string: "https://example.com/files/report.pdf")!

  @Test
  func `the app is told of each download a page starts, saved in its folder`() {
    let recordingPage = RecordingPage()
    let page: any Page = recordingPage
    let folder = URL(filePath: "/tmp/DownloadTests", directoryHint: .isDirectory)
    var started: [any Download] = []
    page.downloadsFolder = folder
    page.downloadStarted = { started.append($0) }

    recordingPage.download(url)

    #expect(started.count == 1)
    #expect(started.first?.sourceURL == url)
    #expect(started.first?.fileURL == folder.appending(path: "report.pdf"))
  }

  @Test
  func `a download's progress and state are observable through the protocol`() {
    let recordingDownload = RecordingPage().download(url)
    let download: any Download = recordingDownload
    let changes = ChangeCounter()

    withObservationTracking {
      _ = download.state
    } onChange: {
      changes.increment()
    }
    recordingDownload.receive(10, of: 10)

    #expect(changes.count == 1)
    #expect(download.state == .finished)
    #expect(download.bytesReceived == 10)
  }

  @Test
  func `a cancelled download can be retried`() {
    let download: any Download = RecordingPage().download(url)

    download.cancel()
    #expect(download.state == .cancelled)
    download.retry()

    #expect(download.state == .inProgress)
  }
}
