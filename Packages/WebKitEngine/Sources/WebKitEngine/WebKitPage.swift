import EngineInterface
import Foundation
import SwiftUI
import WebKit

/// A page backed by WebKit's `WebPage`.
///
/// Every state property forwards to the `WebPage`, which is itself observable,
/// so observers of this page are tracking the `WebPage` underneath.
@MainActor
final class WebKitPage: Page {
  private let webPage = WebPage()

  var currentURL: URL? {
    webPage.url
  }

  var title: String {
    webPage.title
  }

  var isLoading: Bool {
    webPage.isLoading
  }

  var estimatedProgress: Double {
    webPage.estimatedProgress
  }

  var canGoBack: Bool {
    !webPage.backForwardList.backList.isEmpty
  }

  var canGoForward: Bool {
    !webPage.backForwardList.forwardList.isEmpty
  }

  var contentView: AnyView {
    AnyView(WebView(webPage))
  }

  func load(_ url: URL) {
    webPage.load(url)
  }

  func reload() {
    webPage.reload()
  }

  func stopLoading() {
    webPage.stopLoading()
  }

  func goBack() {
    guard let previous = webPage.backForwardList.backList.last else { return }

    webPage.load(previous)
  }

  func goForward() {
    guard let next = webPage.backForwardList.forwardList.first else { return }

    webPage.load(next)
  }
}
