import BrowserData
import EngineInterface
import Foundation
import Observation

/// Every download started in any window, newest first, for the Downloads
/// window, with the ones that ended in earlier launches after them.
/// Downloads live on here when their tab closes. A store that fails is
/// ignored: the list still works for this launch.
@MainActor
@Observable
final class DownloadList {
  private(set) var downloads: [any Download] = []

  /// Where pages save downloads: the user's Downloads folder.
  let folder: URL

  @ObservationIgnored private let store: (any DownloadStore)?
  @ObservationIgnored private var watchers: [Task<Void, Never>] = []

  init(folder: URL = .downloadsDirectory, store: (any DownloadStore)? = nil) {
    self.folder = folder
    self.store = store
  }

  isolated deinit {
    for watcher in watchers {
      watcher.cancel()
    }
  }

  /// Adds the downloads that ended in earlier launches after this launch's.
  func load() async {
    let records = (try? await store?.downloads()) ?? []
    downloads += records.map(SavedDownload.init)
  }

  func add(_ download: any Download) {
    downloads.insert(download, at: 0)
    watchers.append(saveWhenEnded(download))
  }

  /// Removes every download that is not in progress, and forgets the saved
  /// ones. The files stay.
  func clear() {
    downloads.removeAll { $0.state != .inProgress }
    Task { [store] in try? await store?.deleteDownloads() }
  }

  /// Has `page` save its downloads in ``folder`` and report them here.
  func connect(_ page: any Page) {
    page.downloadsFolder = folder
    page.downloadStarted = { [weak self] download in
      self?.add(download)
    }
  }

  /// Saves `download` once it finishes or fails. A cancelled one is not
  /// kept; a retried one is saved again when it ends.
  private func saveWhenEnded(_ download: any Download) -> Task<Void, Never> {
    Task { [store] in
      let states = Observations { download.state }
      for await state in states {
        guard let store, let record = Self.record(of: download, in: state) else { continue }

        try? await store.saveDownload(record)
      }
    }
  }

  private static func record(of download: any Download, in state: DownloadState)
    -> DownloadRecord?
  {
    let failure: String?
    switch state {
    case .finished: failure = nil
    case .failed(let description): failure = description
    case .inProgress, .cancelled, .blocked: return nil
    }
    return DownloadRecord(
      sourceURL: download.sourceURL, fileURL: download.fileURL,
      byteCount: download.bytesReceived, failure: failure, endedAt: .now)
  }
}
