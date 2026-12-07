import EngineInterface
import Foundation
import Observation
import SwiftUI

/// A page that renders nothing and records what it was asked to load.
@MainActor
@Observable
final class RecordingPage: Page {
  private(set) var currentURL: URL?
  private(set) var title = ""
  private(set) var isLoading = false
  private(set) var estimatedProgress = 0.0
  private(set) var canGoBack = false
  private(set) var canGoForward = false
  private(set) var lastNavigationFailure: NavigationFailure?
  private(set) var icon: PageIcon?
  var downloadsFolder = URL.downloadsDirectory
  var downloadStarted: ((any Download) -> Void)?

  var contentView: AnyView {
    AnyView(Text(title))
  }

  func load(_ url: URL) {
    lastNavigationFailure = nil
    currentURL = url
    title = url.host() ?? ""
  }

  /// Ends the navigation in progress the way an engine would when it fails.
  func fail(with failure: NavigationFailure) {
    lastNavigationFailure = failure
  }

  /// Takes an icon the way an engine does once it has fetched one.
  func show(_ icon: PageIcon) {
    self.icon = icon
  }

  /// Starts a download the way an engine does when a response is one.
  @discardableResult
  func download(_ url: URL) -> RecordingDownload {
    let name = DownloadFilename(contentDisposition: nil, url: url)
    let download = RecordingDownload(
      sourceURL: url, fileURL: name.uniqueFileURL(in: downloadsFolder))
    downloadStarted?(download)
    return download
  }

  func reload() {}

  func stopLoading() {}

  func goBack() {}

  func goForward() {}
}
