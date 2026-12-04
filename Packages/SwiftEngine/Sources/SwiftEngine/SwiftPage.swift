import DisplayList
import DocumentLoader
import EngineInterface
import Foundation
import SwiftUI
import Typesetting
import WebURL

/// A page rendered by this repo's own engine.
///
/// A navigation fetches and parses off the main actor, then styles, lays out,
/// and paints for the page's viewport, also off the main actor; only the
/// results land here. Its document is kept, so a new viewport only runs the
/// stages after parsing again. No scripts run.
@MainActor
@Observable
final class SwiftPage: Page {
  private(set) var currentURL: URL?
  private(set) var title = ""
  private(set) var isLoading = false
  private(set) var estimatedProgress = 0.0
  private(set) var lastNavigationFailure: NavigationFailure?

  /// What the content view draws: the current document for the current
  /// viewport, or nil before anything has loaded. Set through `show`.
  var rendered: RenderedPage?

  /// The address of the link under the pointer, when it is one this page
  /// would follow. Set through `hover(at:)`.
  var hoveredLink: WebURL?

  private(set) var history = SessionHistory()

  @ObservationIgnored let fetcher: DocumentFetcher
  @ObservationIgnored let preparation: PagePreparation
  @ObservationIgnored var document: LoadedDocument?
  @ObservationIgnored var viewport = Viewport.initial
  var renderer = PageRenderingState()
  @ObservationIgnored private var navigation: PendingNavigation?
  @ObservationIgnored private var navigationCount = 0

  init(fetcher: DocumentFetcher, textMeasurer: any TextMeasuring = TextMeasurer()) {
    self.fetcher = fetcher
    preparation = PagePreparation(textMeasurer: textMeasurer)
  }

  isolated deinit {
    navigation?.task.cancel()
  }

  var canGoBack: Bool { history.canGoBack }

  var canGoForward: Bool { history.canGoForward }

  var contentView: AnyView {
    AnyView(PageContentView(page: self))
  }

  func load(_ url: URL) {
    guard let webURL = WebURL(url.absoluteString) else {
      lastNavigationFailure = NavigationFailure(
        reason: .other, url: url, description: "\(url.absoluteString) is not a valid address")
      return
    }
    navigate(to: webURL, kind: .push)
  }

  func reload() {
    guard let current = history.current else { return }
    navigate(to: current.url, kind: .reload)
  }

  func stopLoading() {
    guard let navigation else { return }
    navigation.task.cancel()
    self.navigation = nil
    finishLoading(progress: 0)
    lastNavigationFailure = LoadFailure(reason: .cancelled, description: "Stopped")
      .navigationFailure(url: URL(string: navigation.url.serialized))
  }

  func goBack() {
    guard let index = history.previousIndex else { return }
    navigate(to: history.entries[index].url, kind: .traverse(index: index))
  }

  func goForward() {
    guard let index = history.nextIndex else { return }
    navigate(to: history.entries[index].url, kind: .traverse(index: index))
  }

  /// Starts a navigation, replacing any under way: fetch, parse, title,
  /// render, then commit to the history. A navigation that is no longer the
  /// latest when a step ends is dropped.
  func navigate(to url: WebURL, kind: NavigationKind) {
    navigation?.task.cancel()
    navigationCount += 1
    let number = navigationCount
    lastNavigationFailure = nil
    isLoading = true
    estimatedProgress = 0.1
    let task = Task { [weak self, fetcher, preparation] in
      do {
        let document = try await fetcher.document(at: url)
        guard let self, self.isCurrentNavigation(number) else { return }
        estimatedProgress = 0.5
        let title = await preparation.title(of: document)
        let target = viewport
        let rendered = await preparation.render(document, for: target)
        guard isCurrentNavigation(number) else { return }
        commit(document, title: title, rendered: (rendered, target), kind: kind)
      } catch {
        guard let self, self.isCurrentNavigation(number) else { return }
        navigation = nil
        finishLoading(progress: 0)
        let failure = (error as? LoadFailure) ?? LoadFailure(transportError: error)
        lastNavigationFailure = failure.navigationFailure(url: URL(string: url.serialized))
      }
    }
    navigation = PendingNavigation(number: number, url: url, task: task)
  }

  private func isCurrentNavigation(_ number: Int) -> Bool {
    navigation?.number == number && !Task.isCancelled
  }

  private func commit(
    _ document: LoadedDocument,
    title: String,
    rendered: (page: RenderedPage, viewport: Viewport),
    kind: NavigationKind
  ) {
    navigation = nil
    self.document = document
    renderer.documentCount += 1
    switch kind {
    case .push: history.push(document.url, document: renderer.documentCount)
    case .reload: history.replaceCurrent(with: document.url, document: renderer.documentCount)
    case .traverse(let index):
      history.move(to: index, url: document.url, document: renderer.documentCount)
    }
    currentURL = URL(string: document.url.serialized)
    self.title = title
    hoveredLink = nil
    show(rendered.page, for: rendered.viewport)
    finishLoading(progress: 1)
  }

  private func finishLoading(progress: Double) {
    isLoading = false
    estimatedProgress = progress
  }
}
