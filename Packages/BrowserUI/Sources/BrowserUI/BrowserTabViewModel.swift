import EngineInterface
import Foundation
import Observation
import SwiftUI

/// The state and actions behind one browser tab: a page from some engine,
/// plus what the person is typing into the address bar.
@MainActor
@Observable
final class BrowserTabViewModel {
  /// The name of the engine rendering this tab.
  let engineName: String

  private let page: any Page

  /// What has been typed into the address bar and not yet submitted.
  /// `nil` when the address bar is showing the page's own URL.
  private var typedAddress: String?

  convenience init(engine: any Engine) {
    self.init(engineName: engine.name, page: engine.makePage())
  }

  init(engineName: String, page: any Page) {
    self.engineName = engineName
    self.page = page
  }

  /// The text in the address bar: what is being typed, or else the page's URL.
  var addressText: String {
    get { typedAddress ?? page.currentURL?.absoluteString ?? "" }
    set { typedAddress = newValue }
  }

  /// The tab's title: the page's title, or its host while it has none.
  var title: String {
    guard page.title.isEmpty else { return page.title }

    return page.currentURL?.host() ?? "New Tab"
  }

  var isLoading: Bool {
    page.isLoading
  }

  /// How far along the current load is, from `0.0` to `1.0`.
  var progress: Double {
    page.estimatedProgress
  }

  var canGoBack: Bool {
    page.canGoBack
  }

  var canGoForward: Bool {
    page.canGoForward
  }

  /// The engine's view of the page.
  var content: AnyView {
    page.contentView
  }

  func load(_ url: URL) {
    typedAddress = nil
    page.load(url)
  }

  /// Loads what is in the address bar. Text that is not an address is left
  /// in place for the person to fix.
  func submitAddress() {
    guard let url = TypedAddress(text: addressText).url else { return }

    load(url)
  }

  /// Puts the page's URL back in the address bar.
  func discardTypedAddress() {
    typedAddress = nil
  }

  func goBack() {
    typedAddress = nil
    page.goBack()
  }

  func goForward() {
    typedAddress = nil
    page.goForward()
  }

  /// Stops the load in progress, or reloads when there is none.
  func reloadOrStop() {
    guard !page.isLoading else { return page.stopLoading() }

    typedAddress = nil
    page.reload()
  }
}
