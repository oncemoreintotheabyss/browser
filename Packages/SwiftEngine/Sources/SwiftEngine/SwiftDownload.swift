import DocumentLoader
import EngineInterface
import Foundation
import Observation
import WebURL

/// A response a Swift page saves instead of showing. The transport hands
/// over a whole body at once, so a download has no progress: it is saved,
/// or it failed.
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

  func cancel() {
    guard state == .inProgress else { return }

    fetch?.cancel()
    fetch = nil
    state = .cancelled
    try? FileManager.default.removeItem(at: fileURL)
  }

  /// Fetches the address again and saves what comes back, whatever its type.
  func retry() {
    guard state != .inProgress, state != .finished, let url = WebURL(sourceURL.absoluteString)
    else { return }

    state = .inProgress
    bytesReceived = 0
    fetch = Task { [weak self, fetcher] in
      let result = await Result { () async throws(LoadFailure) -> FetchedResource in
        try await fetcher.resource(at: url)
      }
      guard let self, !Task.isCancelled else { return }

      self.finishRetry(with: result)
    }
  }

  private func finishRetry(with result: Result<FetchedResource, LoadFailure>) {
    fetch = nil
    switch result {
    case .success(.file(let response, _)): save(response.body)
    case .success(.document(let fetched)):
      state = .failed("\(fetched.document.url.serialized) is a page now")
    case .failure(let failure): state = .failed(failure.description)
    }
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
