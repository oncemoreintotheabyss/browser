import DocumentLoader
import EngineInterface
import Foundation
import Observation
import WebURL

/// A response a Swift page saves instead of showing: one the page already
/// fetched whole (a navigation to something it cannot show), saved at once,
/// or one fetched for the purpose (a download link, a retry), written to
/// the file chunk by chunk as it arrives, with progress.
@MainActor
@Observable
final class SwiftDownload: Download {
  let sourceURL: URL
  let fileURL: URL
  private(set) var bytesReceived: Int64 = 0
  private(set) var expectedBytes: Int64?
  private(set) var state = DownloadState.inProgress

  @ObservationIgnored private let fetcher: DocumentFetcher
  @ObservationIgnored private var fetch: Task<Void, Never>?

  /// A download of a response already fetched, saved at once.
  init(response: TransportResponse, sourceURL: URL, fileURL: URL, fetcher: DocumentFetcher) {
    self.sourceURL = sourceURL
    self.fileURL = fileURL
    self.fetcher = fetcher
    save(response.body)
  }

  /// A download the page would not fetch, for `reason`; `retry()` fetches it
  /// if the user keeps it.
  init(blocked reason: String, sourceURL: URL, fileURL: URL, fetcher: DocumentFetcher) {
    self.sourceURL = sourceURL
    self.fileURL = fileURL
    self.fetcher = fetcher
    state = .blocked(reason)
  }

  /// A download of a body still arriving, written as it does.
  init(stream: TransportStream, sourceURL: URL, fileURL: URL, fetcher: DocumentFetcher) {
    self.sourceURL = sourceURL
    self.fileURL = fileURL
    self.fetcher = fetcher
    receive(stream)
  }

  func cancel() {
    guard state == .inProgress else { return }

    fetch?.cancel()
    fetch = nil
    state = .cancelled
    try? FileManager.default.removeItem(at: fileURL)
  }

  /// Fetches the address again, streaming, and saves what comes back,
  /// whatever its type.
  func retry() {
    guard state != .inProgress, state != .finished, let url = WebURL(sourceURL.absoluteString)
    else { return }

    state = .inProgress
    bytesReceived = 0
    fetch = Task { [weak self, fetcher] in
      do {
        let stream = try await fetcher.stream(url)
        guard let self, !Task.isCancelled else { return }

        self.receive(stream)
      } catch {
        self?.fail(LoadFailure(transportError: error).description)
      }
    }
  }

  /// Writes `stream`'s body to the file as it arrives.
  private func receive(_ stream: TransportStream) {
    state = .inProgress
    bytesReceived = 0
    expectedBytes = stream.expectedLength
    fetch = Task { [weak self, fileURL] in
      do {
        let file = try DownloadFile(url: fileURL)
        for try await chunk in stream.body {
          try Task.checkCancellation()
          try file.write(chunk)
          self?.bytesReceived += Int64(chunk.count)
        }
        try file.close()
        self?.finish()
      } catch is CancellationError {
        return
      } catch {
        self?.fail(error.localizedDescription)
      }
    }
  }

  private func finish() {
    guard state == .inProgress else { return }

    fetch = nil
    state = .finished
  }

  private func fail(_ description: String) {
    guard state == .inProgress else { return }

    fetch = nil
    state = .failed(description)
  }

  private func save(_ body: [UInt8]) {
    do {
      try Data(body).write(to: fileURL)
      bytesReceived = Int64(body.count)
      expectedBytes = Int64(body.count)
      state = .finished
    } catch {
      state = .failed(error.localizedDescription)
    }
  }
}
