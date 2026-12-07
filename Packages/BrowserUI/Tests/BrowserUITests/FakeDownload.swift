import EngineInterface
import Foundation
import Observation

/// A download that saves nothing, moved along by the test.
@MainActor
@Observable
final class FakeDownload: Download {
  let sourceURL: URL
  let fileURL: URL
  var bytesReceived: Int64 = 0
  var expectedBytes: Int64?
  var state = DownloadState.inProgress
  private(set) var retryCount = 0

  init(sourceURL: URL, fileURL: URL) {
    self.sourceURL = sourceURL
    self.fileURL = fileURL
  }

  func cancel() {
    guard state == .inProgress else { return }

    state = .cancelled
  }

  func retry() {
    guard state != .inProgress, state != .finished else { return }

    retryCount += 1
    state = .inProgress
  }
}
