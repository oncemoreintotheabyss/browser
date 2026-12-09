import EngineInterface
import Foundation
import Observation

/// A file a WebKit page saves instead of showing, fetched with `URLSession`
/// because `WebPage` hands no download to its owner, with WebKit's cookies
/// (`WebKitCookieSession`) and the request the page made when it is known.
@MainActor
@Observable
final class WebKitDownload: Download {
  let sourceURL: URL
  let fileURL: URL
  private(set) var bytesReceived: Int64 = 0
  private(set) var expectedBytes: Int64?
  private(set) var state = DownloadState.inProgress

  @ObservationIgnored private let request: URLRequest
  @ObservationIgnored private var task: URLSessionDownloadTask?

  init(request: URLRequest, sourceURL: URL, fileURL: URL) {
    self.request = request
    self.sourceURL = sourceURL
    self.fileURL = fileURL
    start()
  }

  func cancel() {
    guard state == .inProgress else { return }

    task?.cancel()
    task = nil
    state = .cancelled
    try? FileManager.default.removeItem(at: fileURL)
  }

  func retry() {
    guard state != .inProgress, state != .finished else { return }

    start()
  }

  private func start() {
    bytesReceived = 0
    expectedBytes = nil
    state = .inProgress
    let delegate = WebKitDownloadDelegate(fileURL: fileURL) { [weak self] event in
      Task { @MainActor in self?.handle(event) }
    }
    Task { [request] in
      let session = await WebKitCookieSession.session()
      guard state == .inProgress, task == nil else { return }

      let task = session.downloadTask(with: request)
      task.delegate = delegate
      self.task = task
      task.resume()
      session.finishTasksAndInvalidate()
    }
  }

  private func handle(_ event: WebKitDownloadDelegate.Event) {
    guard state == .inProgress else { return }

    switch event {
    case .progress(let received, let expected):
      bytesReceived = received
      expectedBytes = expected
    case .finished(let received):
      bytesReceived = received
      task = nil
      state = .finished
    case .failed(let description):
      task = nil
      state = .failed(description)
    }
  }
}
