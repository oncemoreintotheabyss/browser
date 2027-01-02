import DOM
import DocumentParser
import JavaScriptCore
import ScriptEngineInterface

/// The windows of a document's `iframe` elements: one realm each, beside the document's own in
/// the engine's context group. An iframe connected to the document gets one over an
/// about:blank document of its own in the document's origin; a navigation replaces it with
/// one whose document the page loads; an iframe removed from the document loses its window,
/// and the window it had is detached.
///
/// https://html.spec.whatwg.org/multipage/iframe-embed-object.html#the-iframe-element
@MainActor
final class ChildWindows {
  let contextGroup: JSContextGroupRef
  let agent: JSValue
  let console: ConsoleSink
  private var windows: [NodeID: JavaScriptCoreRealm] = [:]

  /// The windows detached so far. Scripts may still hold their global objects and call their
  /// functions, which need the window's bindings, so each lives as long as the document's
  /// own window (#2304).
  private var detached: [JavaScriptCoreRealm] = []

  /// The iframes whose window still holds its initial about:blank document.
  private var initial: Set<NodeID> = []

  /// Each iframe's navigation in progress, by a number no other navigation of the realm has.
  private var navigations: [NodeID: Int] = [:]
  private var lastNavigation = 0

  /// Whether the realm has met an `iframe` element. Until it has, a mutation does not look
  /// for frames.
  var mayHaveFrames = false

  init(contextGroup: JSContextGroupRef, agent: JSValue, console: @escaping ConsoleSink) {
    self.contextGroup = contextGroup
    self.agent = agent
    self.console = console
  }

  /// Each iframe's `WindowProxy`, which stays the same object across its navigations.
  private var proxies: [NodeID: JSValue] = [:]

  /// The `WindowProxy` of `element`'s window, if it has one.
  func window(of element: NodeID) -> JSValue? {
    windows[element] == nil ? nil : proxies[element]
  }

  /// Each iframe's navigable, with its target name.
  private var navigablesByElement: [NodeID: Navigable] = [:]

  /// The navigables of the document's iframes, in tree order.
  var navigables: [Navigable] { order.compactMap { navigablesByElement[$0] } }

  /// How many of the document's iframes have a window.
  var count: Int { windows.count }

  /// The iframes with a window, in tree order: the window's document-tree child navigables.
  private var order: [NodeID] = []

  /// How many indexed properties the window has, which the bindings bring up to `count`.
  var indexedCount = 0

  /// The `WindowProxy` of the window of the iframe at `index` in tree order, if there is one.
  ///
  /// https://html.spec.whatwg.org/multipage/nav-history-apis.html#accessing-other-browsing-contexts
  func window(at index: Int) -> JSValue? {
    guard order.indices.contains(index) else { return nil }
    return window(of: order[index])
  }

  /// Gives each iframe connected to `parent`'s document a window, and unloads and detaches
  /// the windows of those no longer connected. Returns the iframes that got a window, in tree
  /// order.
  func update(parent: DOMBindings) -> [NodeID] {
    let host = parent.host
    guard mayHaveFrames, let document = host.document else { return [] }
    let connected = host.tree.dom.elements(
      withLocalName: "iframe", namespace: .htmlNamespace, in: document)
    order = connected
    let stillConnected = Set(connected)
    let removed = windows.filter { !stillConnected.contains($0.key) }
    for element in removed.keys {
      windows[element] = nil
      proxies[element] = nil
      navigablesByElement[element] = nil
      navigations[element] = nil
    }
    // The unload listeners run before the window is detached, and may change the document.
    for realm in removed.values {
      realm.unload()
      realm.detach()
      detached.append(realm)
    }
    let added = connected.filter { windows[$0] == nil }
    for element in added {
      windows[element] = makeAboutBlankWindow(
        of: element, document: document, parent: parent)
    }
    return added
  }

  /// Unloads every window's document, as when the document's own is unloaded.
  func unloadAll() {
    for element in order {
      windows[element]?.unload()
    }
  }

  /// Stops the fetches of every window's document, and of their iframes' documents.
  ///
  /// https://html.spec.whatwg.org/multipage/document-lifecycle.html#abort-a-document-and-its-descendants
  func stopAll() {
    for element in order {
      windows[element]?.stopFetches()
    }
  }

  /// Detaches every window, as when the document's own window is detached.
  func detachAll() {
    for realm in windows.values { realm.detach() }
    detached += windows.values
    windows = [:]
    proxies = [:]
    navigablesByElement = [:]
    order = []
    navigations = [:]
  }

  /// Starts a navigation of `element`'s window, abandoning any it had in progress, and
  /// returns its number.
  func beginNavigation(of element: NodeID) -> Int {
    lastNavigation += 1
    navigations[element] = lastNavigation
    return lastNavigation
  }

  /// Whether `navigation` is still `element`'s navigation in progress.
  func isCurrent(_ navigation: Int, of element: NodeID) -> Bool {
    navigations[element] == navigation
  }

  /// Ends `element`'s navigation in progress.
  func endNavigation(of element: NodeID) {
    navigations[element] = nil
  }

  /// Replaces `element`'s window with a new one whose host has `parent`'s services and no
  /// document yet, for a navigation to put its document in, and unloads and detaches the one
  /// it had (#2258). The iframe's `WindowProxy` forwards to the new window.
  ///
  /// https://html.spec.whatwg.org/multipage/browsing-the-web.html#unload-a-document-and-its-descendants
  func replaceWindow(of element: NodeID, parent: DOMBindings) -> FrameWindow {
    let replaced = windows[element]
    if let replaced {
      replaced.unload()
      replaced.detach()
      detached.append(replaced)
    }
    let childHost = Self.childHost(of: parent.host, tree: DocumentTree(), document: nil)
    let realm = makeRealm(of: element, host: childHost, parent: parent)
    if initial.remove(element) != nil { realm.bindings?.replacedInitialWindow = replaced?.bindings }
    windows[element] = realm
    return FrameWindow(realm: realm, host: childHost)
  }

  /// A window whose document is a new about:blank one that takes its creator's origin and,
  /// as its about base URL, its creator's base URL.
  ///
  /// https://html.spec.whatwg.org/multipage/document-sequences.html#creating-a-new-browsing-context
  private func makeAboutBlankWindow(
    of element: NodeID,
    document creator: NodeID,
    parent: DOMBindings
  ) -> JavaScriptCoreRealm {
    let childHost = Self.aboutBlankHost(of: parent.host, creator: creator)
    initial.insert(element)
    return makeRealm(of: element, host: childHost, parent: parent)
  }

  /// A host, with the services of `host`, for a new about:blank document that takes the
  /// origin of `creator`, a document of `host`, and its base URL as its about base URL.
  static func aboutBlankHost(of host: DocumentHost, creator: NodeID) -> DocumentHost {
    var tree = DocumentTree()
    let document = tree.parseDocument("")
    tree.dom.setURL("about:blank", of: document)
    tree.dom.setOrigin(host.tree.dom.origin(of: creator), of: document)
    tree.dom.setAboutBaseURL(DOMBindings.baseURL(of: creator, in: host), of: document)
    let childHost = Self.childHost(of: host, tree: tree, document: document)
    // Its policy container is a clone of its creator's.
    childHost.referrerPolicy = host.referrerPolicy
    return childHost
  }

  /// A window for `element`, made with its `WindowProxy`, which `parent` makes for the
  /// iframe's first window. Its ancestors are `parent`'s document and that one's own.
  private func makeRealm(
    of element: NodeID,
    host: DocumentHost,
    parent: DOMBindings
  ) -> JavaScriptCoreRealm {
    host.ancestorOrigins =
      [parent.host.tree.dom.origin(of: element)] + parent.host.ancestorOrigins
    let proxy =
      proxies[element] ?? parent.shared.invokeMethod("makeWindowProxy", withArguments: [])
    proxies[element] = proxy
    let name = parent.host.tree.dom.attribute("name", of: element) ?? ""
    let navigable =
      navigablesByElement[element] ?? Navigable(parent: parent.navigable, name: name)
    navigablesByElement[element] = navigable
    return JavaScriptCoreRealm(
      contextGroup: contextGroup, agent: agent, console: console, document: host,
      navigable: navigable, parent: parent.window, windowProxy: proxy,
      navigatesFrame: { [weak parent] in
        parent?.navigateFrame(of: element, to: $0)
      })
  }

  /// A host for a child window's document, with the services of its parent's host.
  static func childHost(
    of host: DocumentHost,
    tree: DocumentTree,
    document: NodeID?
  ) -> DocumentHost {
    DocumentHost(
      tree: tree, document: document, selectors: host.selectors,
      computedStyle: host.computedStyle, timers: host.timers, headerRules: host.headerRules,
      urls: host.urls, urlPatterns: host.urlPatterns, fetcher: host.fetcher, forms: host.forms,
      mimeTypes: host.mimeTypes, encodings: host.encodings, base64: host.base64,
      cookieStore: host.cookieStore, documentCookies: host.documentCookies,
      styleDeclarations: host.styleDeclarations,
      frames: host.frames, scripts: host.scripts, images: host.images, baseURLs: host.baseURLs,
      trustedTypes: host.trustedTypes, policyDelivery: host.policyDelivery,
      eventHandlerAttributes: host.eventHandlerAttributes, inlineStyles: host.inlineStyles,
      sanitizing: host.sanitizing,
      windowGeometry: host.windowGeometry)
  }
}
