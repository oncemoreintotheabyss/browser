import EngineInterface
import Foundation
import Testing

@testable import BrowserUI

/// The line under each download in the Downloads window.
@MainActor
struct DownloadStatusTests {
  private func download(state: DownloadState, received: Int64, expected: Int64?) -> FakeDownload {
    let download = FakeDownload(
      sourceURL: URL(string: "https://example.com/a.zip")!,
      fileURL: URL(filePath: "/tmp/a.zip"))
    download.state = state
    download.bytesReceived = received
    download.expectedBytes = expected
    return download
  }

  @Test
  func `in progress shows how much of how much`() {
    let status = DownloadStatus(
      download(state: .inProgress, received: 1_500_000, expected: 3_000_000))

    #expect(status.text == "1.5 MB of 3 MB")
    #expect(status.fractionDone == 0.5)
  }

  @Test
  func `without a known size, progress is only how much`() {
    let status = DownloadStatus(download(state: .inProgress, received: 2_000, expected: nil))

    #expect(status.text == "2 kB")
    #expect(status.fractionDone == nil)
  }

  @Test
  func `blocked says why`() {
    let status = DownloadStatus(
      download(state: .blocked("insecure connection"), received: 0, expected: nil))

    #expect(status.text == "Blocked: insecure connection")
    #expect(status.fractionDone == nil)
  }

  @Test
  func `finished, failed, and cancelled say so`() {
    #expect(
      DownloadStatus(download(state: .finished, received: 3_000_000, expected: nil)).text == "3 MB")
    #expect(
      DownloadStatus(download(state: .failed("No network."), received: 0, expected: nil)).text
        == "Failed: No network.")
    #expect(
      DownloadStatus(download(state: .cancelled, received: 10, expected: nil)).text == "Cancelled")
  }
}
