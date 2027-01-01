import DOM
import DisplayList
import DocumentLoader
import EngineInterface
import Fetch
import Foundation
import JavaScriptCoreEngine
import ScriptEngineInterface
import Style
import SwiftUI
import Typesetting
import WebURL

/// A page rendered by this repo's own engine.
///
/// A navigation fetches and parses off the main actor, then styles, lays out,
/// and paints for the page's viewport, also off the main actor; only the
/// results land here. Its document is kept, so a new viewport only runs the
/// stages after parsing again. Scripts run once, on the main actor, while the
/// document is parsed again with them (`PageScripting`).
@MainActor
@Observable
final class SwiftPage: Page {
  private(set) var currentURL: URL?
  /// The document's title. A script's change of it is set in `SwiftPage+Changes`.
  var title = ""
  private(set) var isLoading = false
  private(set) var estimatedProgress = 0.0
  private(set) var lastNavigationFailure: NavigationFailure?

  /// The site icon, set through `loadIcon(of:)` in `SwiftPage+Icon`.
  var icon: PageIcon?
  @ObservationIgnored var downloadsFolder = URL.downloadsDirectory

  /// Kept, and nothing more: this engine plays no sound or video yet.
  var isMediaSuspended = false

  /// Moves a text file's text, and no other document's (`TextFilePlace`).
  var topInset = 0.0 {
    didSet {
      guard let viewSize else { return }
      viewportDidChange(to: viewSize, scale: displayScale)
    }
  }
  private var storedZoom = 1.0

  /// The page is laid out for the view's size divided by the zoom, drawn
  /// at the display's scale times the zoom, and shown that much larger.
  var zoom: Double {
    get { storedZoom }
    set {
      storedZoom = PageZoom.limited(newValue)
      guard let viewSize else { return }
      viewportDidChange(to: viewSize, scale: displayScale)
    }
  }

  /// The content view's own size and display scale, before zoom: none
  /// until the view is laid out.
  @ObservationIgnored var viewSize: Size?
  @ObservationIgnored var displayScale = 1.0
  @ObservationIgnored var downloadStarted: ((any Download) -> Void)?
  @ObservationIgnored var linkFollowed: ((URL) -> Void)?

  /// What the content view draws: the current document for the current
  /// viewport, or nil before anything has loaded. Set through `show`.
  var rendered: RenderedPage?

  /// The address of the link under the pointer, when it is one this page
  /// would follow. Set through `hover(at:)`.
  var hoveredLink: WebURL?

  /// Changed by navigations, fragment navigations, and traversals, in this
  /// file and in `SwiftPage+Scrolling`.
  var history = SessionHistory()

  /// Where the content view should scroll next. Set through `scroll(to:)`.
  var scrollRequest: ScrollRequest?

  /// Where the content view is scrolled, as it last said through
  /// `scrollPositionDidChange(to:)` or as last requested.
  @ObservationIgnored var scrollPosition = 0.0
  @ObservationIgnored var scrollRequestCount = 0

  /// The selected text, in the DOM, or nil. Changed through
  /// `SwiftPage+Selection`.
  @ObservationIgnored var selection: DOM.Selection?
  @ObservationIgnored var selectionAnchor: SelectionAnchor?
  @ObservationIgnored var selectionPainter = SelectionPaintingState()

  /// The color selected text is highlighted in: the system's, which the
  /// content view resolves and sets.
  @ObservationIgnored var selectionColor = DisplayListColor(red: 0.7, green: 0.84, blue: 1)

  /// The pictures of the shown rendering's bands, kept while scrolling.
  @ObservationIgnored let bandImages = BandImageCache()

  @ObservationIgnored let fetcher: DocumentFetcher
  @ObservationIgnored let preparation: PagePreparation
  @ObservationIgnored let scripting: PageScripting
  @ObservationIgnored var document: PreparedDocument?

  /// The shown document's scripts, kept for as long as it is shown; nil when it has none.
  @ObservationIgnored private(set) var live: LiveDocument?
  /// How many of the page's content views are on screen: a count, because a view that replaces
  /// another may appear before the other is gone.
  @ObservationIgnored var visibleViewCount = 0 {
    didSet { live?.isShowing = isShowing }
  }
  /// False in a tab that is not selected, whose timers fire less often (`PageTimers`).
  var isShowing: Bool { visibleViewCount > 0 }
  /// Showing what they have changed, while there is anything to show. Set in
  /// `SwiftPage+Changes`.
  @ObservationIgnored var changes: Task<Void, Never>?
  /// Where the page is shown, or nil until its content view has said; a
  /// document that arrives before then is rendered when it does.
  @ObservationIgnored var viewport: Viewport?
  var renderer = PageRenderingState()
  @ObservationIgnored private var navigation: PendingNavigation?
  @ObservationIgnored private var navigationCount = 0
  @ObservationIgnored var iconLoad: Task<Void, Never>?
  /// The shown document's stylesheets and images that missed the time limit, still loading.
  /// Set in `SwiftPage+LateStylesheets`.
  @ObservationIgnored var lateStylesheets: Task<Void, Never>?

  /// What find in page last looked for, found, and selected. Changed in
  /// `SwiftPage+Find`.
  @ObservationIgnored var findText = ""
  @ObservationIgnored var findResult = FindResult.none
  @ObservationIgnored var findSelection: DOM.Selection?

  /// - Parameter stylesheetTimeLimit: How long a document waits for its stylesheets and
  ///   images before it is shown without the ones still loading.
  init(
    fetcher: DocumentFetcher, textMeasurer: any TextMeasuring = TextMeasurer(),
    stylesheetTimeLimit: Duration = .seconds(1)
  ) {
    self.fetcher = fetcher
    preparation = PagePreparation(
      textMeasurer: textMeasurer, subresources: fetcher.subresourceFetcher,
      timeLimit: stylesheetTimeLimit)
    scripting = PageScripting(
      engine: JavaScriptCoreEngine(), fetcher: ScriptFetcher(fetcher: fetcher.subresourceFetcher),
      textMeasurer: textMeasurer)
  }

  isolated deinit {
    navigation?.task.cancel()
    lateStylesheets?.cancel()
    changes?.cancel()
    live?.stop()
    document?.subresources.cancel()
    iconLoad?.cancel()
  }

  /// Whether a navigation is under way.
  var isNavigating: Bool { navigation != nil }

  var canGoBack: Bool { history.canGoBack }

  var canGoForward: Bool { history.canGoForward }

  var contentView: AnyView {
    AnyView(PageContentView(page: self))
  }

  func load(_ url: URL) {
    guard let webURL = WebURL(url.absoluteString) else { return refuse(url) }
    navigate(to: webURL, kind: .push)
  }

  /// Reports that `url` is no address this engine can load.
  func refuse(_ url: URL) {
    lastNavigationFailure = NavigationFailure(
      reason: .other, url: url, description: "\(url.absoluteString) is not a valid address")
  }

  func reload() {
    guard let current = history.current else { return }
    navigate(to: current.url, kind: .reload)
  }

  func stopLoading() {
    guard let navigation else { return stopLateStylesheets() }
    navigation.task.cancel()
    self.navigation = nil
    finishLoading(progress: 0)
    lastNavigationFailure = LoadFailure(reason: .cancelled, description: "Stopped")
      .navigationFailure(url: URL(string: navigation.url.serialized))
  }

  func goBack() {
    guard let index = history.previousIndex else { return }
    traverse(to: index)
  }

  func goForward() {
    guard let index = history.nextIndex else { return }
    traverse(to: index)
  }

  /// Goes to the entry at `index`: only scrolls when it shows the current
  /// document, and fetches its address again otherwise.
  private func traverse(to index: Int) {
    let entry = history.entries[index]
    guard entry.document != history.current?.document else {
      return traverseWithinDocument(to: index)
    }
    navigate(to: entry.url, kind: .traverse(index: index))
  }

  /// Starts a navigation, replacing any under way: fetch, parse, title,
  /// render, then commit to the history. A navigation that is no longer the
  /// latest when a step ends is dropped. A new entry for a fragment of the
  /// shown document only scrolls.
  func navigate(to url: WebURL, kind: NavigationKind) {
    if kind == .push, isFragmentNavigation(to: url) {
      return navigateToFragment(url)
    }
    startNavigation(to: url, kind: kind) { [fetcher] in try await fetcher.resource(at: url) }
  }

  /// Starts a navigation to what `resource` gives, whose address is `url` unless it was
  /// redirected.
  func startNavigation(
    to url: WebURL, kind: NavigationKind,
    resource: @escaping @Sendable () async throws -> FetchedResource
  ) {
    navigation?.task.cancel()
    lateStylesheets?.cancel()
    lateStylesheets = nil
    document?.subresources.cancel()
    navigationCount += 1
    let number = navigationCount
    lastNavigationFailure = nil
    isLoading = true
    estimatedProgress = 0.1
    let source = history.current?.url
    let task = Task { [weak self, preparation, scripting] in
      do {
        let resource = try await resource()
        guard let self, self.isCurrentNavigation(number) else { return }
        guard case .document(let fetched) = resource else {
          if case .file(let response, _) = resource {
            download(response, from: url, source: source)
          }
          return
        }
        let scripted = await scripting.run(fetched, environment: styleEnvironment)
        guard isCurrentNavigation(number) else { return }
        await prepareAndCommit(scripted, client: fetched.client, navigation: number, kind: kind)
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

  /// Prepares and renders a navigation's document, then commits it, unless the navigation is
  /// no longer the latest by then.
  private func prepareAndCommit(
    _ scripted: PageScripting.Result, client: RequestClient?, navigation number: Int,
    kind: NavigationKind
  ) async {
    let loaded = scripted.document
    let title = await preparation.title(of: loaded)
    let stages = await preparation.prepare(loaded, client: client) { [weak self] fraction in
      Task { @MainActor in
        self?.advanceProgress(to: 0.1 + 0.8 * fraction, navigation: number)
      }
    }
    var rendering: (page: RenderedPage, viewport: Viewport)?
    if isCurrentNavigation(number), let target = viewport {
      rendering = (await preparation.render(stages.first, for: target), target)
    }
    guard isCurrentNavigation(number) else {
      stages.rest?.cancel()
      stages.first.subresources.cancel()
      return
    }
    replaceLiveDocument(with: scripted.live)
    commit(stages.first, title: title, rendered: rendering, kind: kind, rest: stages.rest)
  }

  /// What the page is styled for now: its viewport, or a common window's before its content
  /// view has given one.
  var styleEnvironment: MediaEnvironment {
    MediaEnvironment(
      viewport: viewport?.size ?? Size(width: 800, height: 600), scale: viewport?.scale ?? 1)
  }

  /// The scripts of the document about to be committed take over from the last one's.
  private func replaceLiveDocument(with live: LiveDocument?) {
    stopShowingChanges()
    self.live?.stop()
    self.live = live
    guard let live else { return }
    live.environment = styleEnvironment
    live.isShowing = isShowing
    live.taskEnded = { [weak self] in self?.scriptTaskEnded() }
    live.start()
  }

  private func isCurrentNavigation(_ number: Int) -> Bool {
    navigation?.number == number && !Task.isCancelled
  }

  /// Makes `document` the shown one. `rest` is its stylesheets that missed the time limit and
  /// its images, still loading; the page loads until they land.
  private func commit(
    _ document: PreparedDocument,
    title: String,
    rendered: (page: RenderedPage, viewport: Viewport)?,
    kind: NavigationKind,
    rest: PageArrivals?
  ) {
    navigation = nil
    self.document = document
    history.saveScrollPosition(scrollPosition)
    renderer.documentCount += 1
    renderer.preparationCount += 1
    let url = document.loaded.url
    switch kind {
    case .push: history.push(url, document: renderer.documentCount)
    case .reload: history.replaceCurrent(with: url, document: renderer.documentCount)
    case .traverse(let index):
      history.move(to: index, url: url, document: renderer.documentCount)
    }
    currentURL = URL(string: url.serialized)
    self.title = title
    hoveredLink = nil
    selection = nil
    selectionAnchor = nil
    if let rendered {
      show(rendered.page, for: rendered.viewport)
      scrollShownDocument(restoring: kind != .push)
    } else {
      // Rendered, then scrolled, once the content view gives a size.
      renderer.deferredScrollRestores = kind != .push
    }
    if let rest {
      // Progress goes on moving as the late stylesheets and images land.
      awaitLateStylesheets(rest)
    } else {
      finishLoading(progress: 1)
    }
    loadIcon(of: document.loaded)
  }

  /// Shows the current entry's address, after a fragment navigation or a
  /// traversal within the document.
  func showCurrentEntryAddress() {
    currentURL = history.current.flatMap { URL(string: $0.url.serialized) }
  }

  /// Drops the navigation under way, if there is one, without reporting a
  /// failure: a traversal within the document replaced it.
  func cancelNavigation() {
    guard let navigation else { return }
    navigation.task.cancel()
    self.navigation = nil
    finishLoading(progress: 1)
  }

  func finishLoading(progress: Double) {
    isLoading = false
    estimatedProgress = progress
  }

  /// Moves the progress of navigation `number` forward to `value`, while it is still the
  /// latest and still loading; never back.
  private func advanceProgress(to value: Double, navigation number: Int) {
    guard isLoading, number == navigationCount, value > estimatedProgress else { return }
    estimatedProgress = value
  }
}
