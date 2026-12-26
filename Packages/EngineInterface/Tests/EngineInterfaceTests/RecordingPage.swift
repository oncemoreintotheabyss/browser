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
  var isMediaSuspended = false
  var topInset = 0.0
  private var storedZoom = 1.0

  var zoom: Double {
    get { storedZoom }
    set { storedZoom = PageZoom.limited(newValue) }
  }
  var downloadStarted: ((any Download) -> Void)?
  var linkFollowed: ((URL) -> Void)?

  var contentView: AnyView {
    AnyView(Text(title))
  }

  func load(_ url: URL) {
    lastNavigationFailure = nil
    html = nil
    currentURL = url
    title = url.host() ?? ""
  }

  /// The HTML last loaded, if that is what was loaded last.
  private(set) var html: String?

  func load(html: String, baseURL: URL) {
    load(baseURL)
    self.html = html
  }

  /// Follows a link the way an engine does when the person clicks one.
  func follow(_ url: URL) {
    guard let linkFollowed else { return load(url) }

    linkFollowed(url)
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

  private var findText = ""
  private var findResult = FindResult.none

  /// Finds `text` in the title, the only text this page has.
  func find(_ text: String, direction: FindDirection) async -> FindResult {
    let count = text.isEmpty ? 0 : title.lowercased().ranges(of: text.lowercased()).count
    let current = text == findText ? findResult.currentMatch : nil
    findText = text
    findResult = FindResult.moving(from: current, matchCount: count, direction: direction)
    return findResult
  }

  func endFind() {
    findText = ""
    findResult = .none
  }

  func reload() {}

  func stopLoading() {}

  func goBack() {}

  func goForward() {}

  /// A document with only the title, once something has loaded.
  func markup() async -> String? {
    currentURL == nil ? nil : "<html><head><title>\(title)</title></head><body></body></html>"
  }

  /// A blank picture of the asked-for size, once something has loaded.
  func snapshot(of region: CGRect, width: Double) async -> CGImage? {
    guard currentURL != nil, region.width > 0,
      let space = CGColorSpace(name: CGColorSpace.sRGB)
    else { return nil }

    let height = (width * region.height / region.width).rounded()
    let context = CGContext(
      data: nil, width: Int(width), height: Int(height), bitsPerComponent: 8, bytesPerRow: 0,
      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    return context?.makeImage()
  }
}
