import EngineInterface
import Foundation
import Observation
import SwiftUI

/// A page that keeps a history of URLs and never touches the network.
///
/// A load stays in progress until the test calls ``finishLoading(title:)``,
/// so tests can look at the page mid-load.
@MainActor
@Observable
final class FakePage: Page {
  private(set) var history: [URL] = []
  private(set) var historyIndex = 0
  private(set) var title = ""
  private(set) var isLoading = false
  private(set) var estimatedProgress = 0.0
  private(set) var reloadCount = 0
  private(set) var lastNavigationFailure: NavigationFailure?
  var icon: PageIcon?
  @ObservationIgnored var downloadsFolder = URL.downloadsDirectory
  var zoom = 1.0
  var isMediaSuspended = false
  var topInset = 0.0
  @ObservationIgnored var downloadStarted: ((any Download) -> Void)?
  @ObservationIgnored var linkFollowed: ((URL) -> Void)?

  var currentURL: URL? {
    history.isEmpty ? nil : history[historyIndex]
  }

  var canGoBack: Bool {
    historyIndex > 0
  }

  var canGoForward: Bool {
    historyIndex < history.count - 1
  }

  var contentView: AnyView {
    AnyView(Text(title))
  }

  /// Whether a loaded URL becomes the current one only when its load
  /// finishes, as the real engines' pages do, rather than as it starts.
  @ObservationIgnored var showsURLWhenFinished = false
  private var arrivingURL: URL?

  func load(_ url: URL) {
    if showsURLWhenFinished {
      arrivingURL = url
    } else {
      addToHistory(url)
    }
    startLoading()
  }

  /// The HTML the page was last given to show, if any.
  private(set) var loadedHTML: String?

  func load(html: String, baseURL: URL) {
    loadedHTML = html
    load(baseURL)
  }

  private func addToHistory(_ url: URL) {
    history = Array(history.prefix(historyIndex + 1)) + [url]
    historyIndex = history.count - 1
  }

  /// How many matches any text has in this page, as the test sets it.
  var matchCount = 0

  /// The searches asked for, in order.
  private(set) var searches: [(text: String, direction: FindDirection)] = []
  private(set) var hasEndedFind = false
  private var findResult = FindResult.none

  func find(_ text: String, direction: FindDirection) async -> FindResult {
    let isSameSearch = !hasEndedFind && searches.last?.text == text
    let current = isSameSearch ? findResult.currentMatch : nil
    searches.append((text, direction))
    hasEndedFind = false
    findResult = FindResult.moving(
      from: current, matchCount: text.isEmpty ? 0 : matchCount, direction: direction)
    return findResult
  }

  func endFind() {
    hasEndedFind = true
    findResult = .none
  }

  /// How many snapshots the page has been asked for.
  private(set) var snapshotCount = 0

  /// A blank picture `width` pixels wide, once something has loaded.
  func snapshot(of region: CGRect, width: Double) async -> CGImage? {
    snapshotCount += 1
    guard currentURL != nil, region.width > 0,
      let space = CGColorSpace(name: CGColorSpace.sRGB)
    else { return nil }

    let height = (width * region.height / region.width).rounded()
    let context = CGContext(
      data: nil, width: Int(width), height: Int(height), bitsPerComponent: 8, bytesPerRow: 0,
      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    return context?.makeImage()
  }

  /// What the page gives as its HTML, as the test sets it.
  @ObservationIgnored var html: String?

  func markup() async -> String? { html }

  func reload() {
    reloadCount += 1
    startLoading()
  }

  func stopLoading() {
    arrivingURL = nil
    isLoading = false
  }

  func goBack() {
    guard canGoBack else { return }

    historyIndex -= 1
    startLoading()
  }

  func goForward() {
    guard canGoForward else { return }

    historyIndex += 1
    startLoading()
  }

  func finishLoading(title: String) {
    if let arrivingURL {
      addToHistory(arrivingURL)
      self.arrivingURL = nil
    }
    self.title = title
    estimatedProgress = 1.0
    isLoading = false
  }

  /// Ends the load in progress the way an engine does when it fails.
  func failLoading(with failure: NavigationFailure) {
    lastNavigationFailure = failure
    estimatedProgress = 0.0
    isLoading = false
  }

  private func startLoading() {
    lastNavigationFailure = nil
    title = ""
    estimatedProgress = 0.1
    isLoading = true
  }

  /// Starts a download the way an engine does when a response is one.
  @discardableResult
  func startDownload(_ url: URL) -> FakeDownload {
    let download = FakeDownload(
      sourceURL: url, fileURL: downloadsFolder.appending(path: url.lastPathComponent))
    downloadStarted?(download)
    return download
  }
}
