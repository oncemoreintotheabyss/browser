import EngineInterface
import Foundation
import Observation
import SwiftUI

/// A page that shows "hello" for every URL, finishes loading at once, and
/// has no history.
@MainActor
@Observable
final class HelloPage: Page {
  private(set) var currentURL: URL?

  let isLoading = false
  let estimatedProgress = 1.0
  let canGoBack = false
  let canGoForward = false
  let lastNavigationFailure: NavigationFailure? = nil
  let icon: PageIcon? = nil
  var downloadsFolder = URL.downloadsDirectory
  var zoom = 1.0
  var isMediaSuspended = false
  var topInset = 0.0
  var downloadStarted: ((any Download) -> Void)?
  var linkFollowed: ((URL) -> Void)?

  var title: String {
    currentURL == nil ? "" : "hello"
  }

  var contentView: AnyView {
    AnyView(Text("hello"))
  }

  func load(_ url: URL) {
    currentURL = url
  }

  func load(html: String, baseURL: URL) {
    currentURL = baseURL
  }

  func find(_ text: String, direction: FindDirection) async -> FindResult {
    .none
  }

  func endFind() {}

  func snapshot(of region: CGRect, width: Double) async -> CGImage? { nil }

  func markup() async -> String? { nil }

  func reload() {}

  func stopLoading() {}

  func goBack() {}

  func goForward() {}
}
