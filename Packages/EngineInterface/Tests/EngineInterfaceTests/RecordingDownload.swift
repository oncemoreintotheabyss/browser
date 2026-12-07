import EngineInterface
import Foundation
import Observation

/// A download that saves nothing and records what it was asked to do.
@MainActor
@Observable
final class RecordingDownload: Download {
  let sourceURL: URL
  let fileURL: URL
  private(set) var bytesReceived: Int64 = 0
  private(set) var expectedBytes: Int64?
  private(set) var state = DownloadState.inProgress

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

    bytesReceived = 0
    state = .inProgress
  }

  /// Takes bytes the way an engine's download does as they arrive.
  func receive(_ count: Int64, of expected: Int64?) {
    bytesReceived += count
    expectedBytes = expected
    if let expected, bytesReceived >= expected {
      state = .finished
    }
  }
}
