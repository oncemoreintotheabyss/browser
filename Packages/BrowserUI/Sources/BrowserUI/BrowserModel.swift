public import BrowserData
public import EngineInterface
public import Foundation
import Observation

/// The browser as a whole, shared by all its windows: the engines, the store,
/// the settings, the bookmarks, and the open windows, which it saves as the
/// session whenever they change and restores at launch.
///
/// The app makes one, calls nothing on it, and hands it to every
/// ``BrowserWindow``, to ``BrowserCommands``, and to ``BrowserSettingsView``.
@MainActor
@Observable
public final class BrowserModel {
  /// The engines a tab can be rendered with. The first is the default.
  public let engines: [any Engine]

  /// The settings in effect. Change them with ``updateSettings(_:)``.
  public private(set) var settings = BrowserSettings()

  /// The bookmarks, kept up to date for menus and lists.
  let bookmarks: BookmarkLibrary

  /// The pages liked, kept up to date for the Like action and the likes list.
  let likes: KeptPageLibrary

  /// The pages to read later, kept up to date for the Read Later action and
  /// its list. A page stays until it is taken out.
  let readLater: KeptPageLibrary

  /// The page actions nothing else records, such as Flag, for every page.
  let pageActions: PageActionLibrary

  /// Site icons for tabs, bookmarks, and history, shared by every window.
  let siteIcons: SiteIcons

  /// The downloads started since launch, for the Downloads window.
  let downloads: DownloadList

  /// The proxy sign-ins waiting for the user, shown in the window in front.
  let signIns: SignInPrompts

  /// Whether the settings and the saved session have been read.
  private(set) var isLoaded = false

  /// The open windows, in the order they opened.
  private(set) var windows: [BrowserWindowViewModel] = []

  /// The browser window last in front, where a page opened from the
  /// bookmarks or history window goes. Set by ``windowCameToFront(_:)``.
  @ObservationIgnored var frontmostWindow: BrowserWindowViewModel?

  /// A page for the next window to open to, because none was open to show
  /// it. Set by ``openInFrontmostWindow(_:)``.
  @ObservationIgnored var urlForNextWindow: URL?

  let store: any BrowserDataStore

  private let homeURLOverride: URL?

  /// Saved windows waiting for a window to open them.
  private var windowsToRestore: [SavedWindow] = []

  /// Whether a window has been told how many restored windows to open.
  private var hasHandedOutWindowsToOpen = false

  private let sessionSaveDelay: Duration

  @ObservationIgnored private var loading: Task<Void, Never>?
  @ObservationIgnored private var sessionWatcher: Task<Void, Never>?
  @ObservationIgnored private var pendingSessionSave: Task<Void, Never>?

  /// - Parameters:
  ///   - engines: The engines a tab can be rendered with. The first is the
  ///     default; with more than one, each tab offers the choice.
  ///   - store: Where history, bookmarks, the session, and settings are kept.
  ///   - homeURLOverride: A home page that wins over the setting, for
  ///     scripted launches. When given, the last session is not restored.
  ///   - sessionSaveDelay: How long the windows must stay unchanged before
  ///     the session is saved.
  ///   - signIns: The proxy sign-ins to show; the app gives the same one to
  ///     the engines' proxy credential provider.
  public init(
    engines: [any Engine],
    store: any BrowserDataStore,
    homeURLOverride: URL? = nil,
    sessionSaveDelay: Duration = .seconds(1),
    signIns: SignInPrompts = SignInPrompts()
  ) {
    self.engines = engines
    self.store = store
    self.homeURLOverride = homeURLOverride
    self.sessionSaveDelay = sessionSaveDelay
    self.signIns = signIns
    bookmarks = BookmarkLibrary(store: store)
    likes = KeptPageLibrary(type: .like, store: store)
    readLater = KeptPageLibrary(type: .readLater, store: store)
    pageActions = PageActionLibrary(store: store)
    siteIcons = SiteIcons(store: store)
    downloads = DownloadList(store: store)
  }

  isolated deinit {
    loading?.cancel()
    sessionWatcher?.cancel()
    pendingSessionSave?.cancel()
  }

  /// What a new window's first tab loads: the override, else the setting.
  var homeURL: URL? {
    homeURLOverride ?? settings.homeURL
  }

  /// Reads the settings, the bookmarks of every type, the page actions, and
  /// the session to restore, once.
  /// Every caller waits for the same read. A store that cannot be read
  /// leaves the defaults in place.
  func load() async {
    if loading == nil {
      loading = Task { await readStore() }
    }
    await loading?.value
  }

  private func readStore() async {
    settings = (try? await store.loadSettings()) ?? BrowserSettings()
    if homeURLOverride == nil, settings.restoresLastSession {
      let session = try? await store.loadSession()
      windowsToRestore = session?.windows.filter { !$0.tabs.isEmpty } ?? []
    }
    await bookmarks.refresh()
    await likes.refresh()
    await readLater.refresh()
    await pageActions.load()
    await downloads.load()
    isLoaded = true
    watchSession()
  }

  /// Makes the state for a window that is opening: the next saved window
  /// to restore, if any is left, otherwise one tab at the home page. A new
  /// window's drawers start as the last ones were left.
  func openWindow() -> BrowserWindowViewModel {
    let window = BrowserWindowViewModel(
      engines: engines,
      searchProvider: settings.searchProvider,
      store: store,
      siteIcons: siteIcons,
      downloads: downloads,
      pageActions: pageActions,
      readerSettings: settings.reader
    )
    if let lastUsed = settings.drawers.lastUsed {
      window.drawers.restore(lastUsed)
    }
    if let url = urlForNextWindow {
      window.openTab(loading: url)
      urlForNextWindow = nil
    } else if windowsToRestore.isEmpty {
      window.openTab(loading: homeURL)
    } else {
      window.restore(windowsToRestore.removeFirst())
    }
    // Only now, so that restoring a window is not taken for changing it.
    window.drawers.changed = { [weak self] in self?.rememberDrawers($0) }
    window.readerZoomChanged = { [weak self] in self?.setReaderZoom($0) }
    windows.append(window)
    return window
  }

  /// Keeps how a window's drawers were left, for the next new window.
  private func rememberDrawers(_ drawers: SavedDrawers) {
    guard drawers != settings.drawers.lastUsed else { return }

    var newSettings = settings
    newSettings.drawers.lastUsed = drawers
    updateSettings(newSettings)
  }

  /// Draws the articles in every window at `zoom`, and remembers it.
  private func setReaderZoom(_ zoom: Double) {
    var newSettings = settings
    newSettings.reader.zoom = zoom
    updateSettings(newSettings)
  }

  /// How many more windows the first window to open should open, so that
  /// every saved window is restored. Nonzero once at most.
  func takeWindowsToOpen() -> Int {
    guard !hasHandedOutWindowsToOpen else { return 0 }

    hasHandedOutWindowsToOpen = true
    return windowsToRestore.count
  }

  /// Forgets a window that has closed, so the session no longer has it.
  func closeWindow(_ window: BrowserWindowViewModel) {
    windows.removeAll { $0 === window }
    if frontmostWindow === window {
      frontmostWindow = nil
    }
  }

  /// Puts new settings in effect, in every open window, and saves them.
  public func updateSettings(_ newSettings: BrowserSettings) {
    settings = newSettings
    for window in windows {
      window.readerSettings = newSettings.reader
      window.searchProvider = newSettings.searchProvider
    }
    Task { [store] in
      try? await store.saveSettings(newSettings)
    }
  }

  /// The session to save: every open window with tabs, then the saved
  /// windows not restored yet, so they are not lost before they open.
  var savedSession: SavedSession {
    let openWindows = windows.map(\.savedWindow).filter { !$0.tabs.isEmpty }
    return SavedSession(windows: openWindows + windowsToRestore)
  }

  /// Saves the session each time it has stayed unchanged for
  /// ``sessionSaveDelay``.
  private func watchSession() {
    sessionWatcher = Task { [weak self] in
      let sessions = Observations { [weak self] in self?.savedSession }
      for await session in sessions {
        guard let session else { continue }

        self?.saveSession(session)
      }
    }
  }

  private func saveSession(_ session: SavedSession) {
    pendingSessionSave?.cancel()
    pendingSessionSave = Task { [store, sessionSaveDelay] in
      try? await Task.sleep(for: sessionSaveDelay)
      guard !Task.isCancelled else { return }

      try? await store.saveSession(session)
    }
  }
}
