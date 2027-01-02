import DOM
import DocumentParser
import JavaScriptCore
import ScriptEngineInterface

/// The windows a window's `window.open()`, or a target naming no window, opened: top-level windows of their own, each a
/// realm in the engine's context group over an about:blank document in the opener's origin,
/// with the opener as its `opener`. Its `location` navigates it through the page's
/// ``FrameLoading``, as a top-level navigation; `close()` unloads and detaches it.
///
/// https://html.spec.whatwg.org/multipage/document-sequences.html#auxiliary-browsing-context
@MainActor
final class AuxiliaryWindows {
  private let contextGroup: JSContextGroupRef
  private let agent: JSValue
  private let console: ConsoleSink

  private var windows: [Int: JavaScriptCoreRealm] = [:]

  /// Each window's `WindowProxy`, which stays the same object across its navigations.
  private var proxies: [Int: JSValue] = [:]

  /// Each window's navigable, with its target name.
  private var navigables: [Int: Navigable] = [:]

  /// The windows closed or navigated away from, kept as long as the opener's window, since
  /// scripts may still call their functions.
  private var detached: [JavaScriptCoreRealm] = []

  /// The windows opened with `noopener`, whose `opener` is null in every document they hold.
  private var openerless: Set<Int> = []

  /// The windows that still hold their initial about:blank document.
  private var initial: Set<Int> = []

  /// Each window's navigation in progress, by a number no other navigation has.
  private var navigations: [Int: Int] = [:]
  private var lastNavigation = 0
  private var lastWindow = 0

  init(contextGroup: JSContextGroupRef, agent: JSValue, console: @escaping ConsoleSink) {
    self.contextGroup = contextGroup
    self.agent = agent
    self.console = console
  }

  /// Opens a window named `name` over an about:blank document of `opener`'s, navigated as
  /// `request` asks unless its URL is empty or about:blank, and returns its `WindowProxy`.
  /// With `noopener`, the window's `opener` is null, and neither window finds the other by
  /// name.
  ///
  /// https://html.spec.whatwg.org/multipage/nav-history-apis.html#window-open-steps
  func open(
    _ request: NavigationRequest, opener: DOMBindings, name: String = "", noopener: Bool = false
  ) -> JSValue? {
    guard let creator = opener.host.document else { return nil }
    lastWindow += 1
    let window = lastWindow
    if noopener { openerless.insert(window) }
    let navigable =
      noopener
      ? Navigable()
      : Navigable(group: opener.navigable?.group ?? NavigableGroup(), opener: opener.navigable)
    navigables[window] = navigable
    let host = ChildWindows.aboutBlankHost(of: opener.host, creator: creator)
    windows[window] = makeRealm(window, host: host, opener: opener)
    navigable.targetName = name
    initial.insert(window)
    if !["", "about:blank"].contains(request.url) { navigate(window, to: request, opener: opener) }
    return proxies[window]
  }

  /// Navigates `window` as `request` asks through the opener's page, as a top-level navigation from
  /// the opener's document, abandoning any navigation it had in progress.
  func navigate(_ window: Int, to request: NavigationRequest, opener: DOMBindings) {
    guard windows[window] != nil, let frames = opener.host.frames else { return }
    lastNavigation += 1
    let number = lastNavigation
    navigations[window] = number
    let navigation = FrameNavigation(
      makeWindow: { [weak self, weak opener] in
        guard let self, let opener, navigations[window] == number else { return nil }
        return replaceWindow(window, opener: opener)
      },
      finish: { [weak self] in
        guard let self, navigations[window] == number else { return }
        navigations[window] = nil
      },
      client: request.client ?? opener.host.resourceClient, destination: "document",
      referrerPolicy: request.referrerPolicy, blobURLEntry: opener.blobURLEntry(of: request.url),
      post: request.post)
    frames.loadFrame(.url(request.url), navigation: navigation)
  }

  /// Closes `window`: its document unloads and it is detached, so its `closed` is true.
  ///
  /// https://html.spec.whatwg.org/multipage/nav-history-apis.html#dom-window-close
  func close(_ window: Int) {
    guard let realm = windows.removeValue(forKey: window) else { return }
    navigations[window] = nil
    navigables[window] = nil
    realm.unload()
    realm.detach()
    detached.append(realm)
  }

  private func replaceWindow(_ window: Int, opener: DOMBindings) -> FrameWindow? {
    guard let replaced = windows[window] else { return nil }
    navigables[window]?.forgetNameOfAnotherOrigin()
    replaced.unload()
    replaced.detach()
    detached.append(replaced)
    let host = ChildWindows.childHost(of: opener.host, tree: DocumentTree(), document: nil)
    let realm = makeRealm(window, host: host, opener: opener)
    if initial.remove(window) != nil { realm.bindings?.replacedInitialWindow = replaced.bindings }
    windows[window] = realm
    return FrameWindow(realm: realm, host: host)
  }

  private func makeRealm(_ window: Int, host: DocumentHost, opener: DOMBindings)
    -> JavaScriptCoreRealm
  {
    let proxy = proxies[window] ?? opener.shared.invokeMethod("makeWindowProxy", withArguments: [])
    proxies[window] = proxy
    return JavaScriptCoreRealm(
      contextGroup: contextGroup, agent: agent, console: console, document: host,
      navigable: navigables[window], windowProxy: proxy,
      opener: openerless.contains(window) ? nil : opener.window,
      navigatesFrame: { [weak self, weak opener] request in
        guard let self, let opener else { return }
        navigate(window, to: request, opener: opener)
      },
      closesWindow: { [weak self] in self?.close(window) })
  }
}
