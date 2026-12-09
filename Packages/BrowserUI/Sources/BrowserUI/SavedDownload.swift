import BrowserData
import EngineInterface
import Foundation
import Observation

/// A download from an earlier launch, as it ended. It cannot be cancelled
/// or retried: the page that started it is gone.
@MainActor
@Observable
final class SavedDownload: Download {
  let sourceURL: URL
  let fileURL: URL
  let bytesReceived: Int64
  let expectedBytes: Int64?
  let state: DownloadState

  init(_ record: DownloadRecord) {
    sourceURL = record.sourceURL
    fileURL = record.fileURL
    bytesReceived = record.byteCount
    expectedBytes = record.byteCount
    state = record.failure.map(DownloadState.failed) ?? .finished
  }

  func cancel() {}

  func retry() {}
}
