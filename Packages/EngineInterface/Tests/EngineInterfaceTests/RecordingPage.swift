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

  var contentView: AnyView {
    AnyView(Text(title))
  }

  func load(_ url: URL) {
    currentURL = url
    title = url.host() ?? ""
  }

  func reload() {}

  func stopLoading() {}

  func goBack() {}

  func goForward() {}
}
