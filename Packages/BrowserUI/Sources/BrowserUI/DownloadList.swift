import EngineInterface
import Foundation
import Observation

/// Every download started in any window since launch, newest first, for
/// the Downloads window. Downloads live on here when their tab closes.
@MainActor
@Observable
final class DownloadList {
  private(set) var downloads: [any Download] = []

  /// Where pages save downloads: the user's Downloads folder.
  let folder: URL

  init(folder: URL = .downloadsDirectory) {
    self.folder = folder
  }

  func add(_ download: any Download) {
    downloads.insert(download, at: 0)
  }

  /// Removes every download that is not in progress. The files stay.
  func clear() {
    downloads.removeAll { $0.state != .inProgress }
  }

  /// Has `page` save its downloads in ``folder`` and report them here.
  func connect(_ page: any Page) {
    page.downloadsFolder = folder
    page.downloadStarted = { [weak self] download in
      self?.add(download)
    }
  }
}
