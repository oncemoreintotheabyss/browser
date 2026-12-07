import Foundation

/// Follows one download task: reports its progress, and moves the finished
/// file to where the download saves it, which must happen before the
/// delegate method returns.
final class WebKitDownloadDelegate: NSObject, URLSessionDownloadDelegate, Sendable {
  enum Event: Sendable {
    case progress(received: Int64, expected: Int64?)
    case finished(received: Int64)
    case failed(String)
  }

  private let fileURL: URL
  private let report: @Sendable (Event) -> Void

  init(fileURL: URL, report: @escaping @Sendable (Event) -> Void) {
    self.fileURL = fileURL
    self.report = report
  }

  func urlSession(
    _ session: URLSession,
    downloadTask: URLSessionDownloadTask,
    didWriteData bytesWritten: Int64,
    totalBytesWritten: Int64,
    totalBytesExpectedToWrite: Int64
  ) {
    let expected = totalBytesExpectedToWrite > 0 ? totalBytesExpectedToWrite : nil
    report(.progress(received: totalBytesWritten, expected: expected))
  }

  func urlSession(
    _ session: URLSession,
    downloadTask: URLSessionDownloadTask,
    didFinishDownloadingTo location: URL
  ) {
    if let response = downloadTask.response as? HTTPURLResponse,
      !(200..<300).contains(response.statusCode)
    {
      let status = HTTPURLResponse.localizedString(forStatusCode: response.statusCode)
      return report(.failed("The server answered \(response.statusCode): \(status)."))
    }
    do {
      try? FileManager.default.removeItem(at: fileURL)
      try FileManager.default.moveItem(at: location, to: fileURL)
      let size = (try? fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
      report(.finished(received: Int64(size)))
    } catch {
      report(.failed(error.localizedDescription))
    }
  }

  func urlSession(
    _ session: URLSession,
    task: URLSessionTask,
    didCompleteWithError error: (any Error)?
  ) {
    guard let error, (error as? URLError)?.code != .cancelled else { return }

    report(.failed(error.localizedDescription))
  }
}
