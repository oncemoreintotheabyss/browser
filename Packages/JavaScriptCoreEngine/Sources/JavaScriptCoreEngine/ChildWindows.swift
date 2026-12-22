import DOM
import DocumentParser
import JavaScriptCore
import ScriptEngineInterface

/// The windows of a document's `iframe` elements: one realm each, beside the document's own in
/// the engine's context group, over an about:blank document of their own in the document's
/// origin. An iframe connected to the document gets one; one removed from it loses it, and the
/// window it had is detached.
///
/// Only an iframe with no `src` is modelled: its window keeps its initial about:blank document.
///
/// https://html.spec.whatwg.org/multipage/iframe-embed-object.html#the-iframe-element
@MainActor
final class ChildWindows {
  private let contextGroup: JSContextGroupRef
  private let agent: JSValue
  private let console: ConsoleSink
  private var windows: [NodeID: JavaScriptCoreRealm] = [:]

  /// Whether the realm has met an `iframe` element. Until it has, a mutation does not look
  /// for frames.
  var mayHaveFrames = false

  init(contextGroup: JSContextGroupRef, agent: JSValue, console: @escaping ConsoleSink) {
    self.contextGroup = contextGroup
    self.agent = agent
    self.console = console
  }

  /// The global object of `element`'s window, if it has one.
  func window(of element: NodeID) -> JSValue? {
    windows[element]?.context.globalObject
  }

  /// How many of the document's iframes have a window.
  var count: Int { windows.count }

  /// Gives each iframe connected to `host`'s document a window and detaches the windows of
  /// those no longer connected. Returns the iframes that got a window, in tree order.
  func update(host: DocumentHost, parent: JSValue) -> [NodeID] {
    guard mayHaveFrames, let document = host.document else { return [] }
    let connected = host.tree.dom.elements(
      withLocalName: "iframe", namespace: .htmlNamespace, in: document)
    let stillConnected = Set(connected)
    for (element, realm) in windows where !stillConnected.contains(element) {
      realm.detach()
      windows[element] = nil
    }
    let added = connected.filter { windows[$0] == nil }
    for element in added {
      windows[element] = makeWindow(host: host, document: document, parent: parent)
    }
    return added
  }

  /// Detaches every window, as when the document's own window is detached.
  func detachAll() {
    for realm in windows.values { realm.detach() }
    windows = [:]
  }

  /// A window whose document is a new about:blank one that takes its creator's origin and,
  /// as its about base URL, its creator's base URL.
  ///
  /// https://html.spec.whatwg.org/multipage/document-sequences.html#creating-a-new-browsing-context
  private func makeWindow(
    host: DocumentHost,
    document creator: NodeID,
    parent: JSValue
  ) -> JavaScriptCoreRealm {
    var tree = DocumentTree()
    let document = tree.parseDocument("")
    tree.dom.setURL("about:blank", of: document)
    tree.dom.setOrigin(host.tree.dom.origin(of: creator), of: document)
    tree.dom.setAboutBaseURL(DOMBindings.baseURL(of: creator, in: host.tree.dom), of: document)
    let childHost = DocumentHost(
      tree: tree, document: document, selectors: host.selectors,
      computedStyle: host.computedStyle, timers: host.timers, headerRules: host.headerRules,
      urls: host.urls, urlPatterns: host.urlPatterns, fetcher: host.fetcher, forms: host.forms,
      mimeTypes: host.mimeTypes, encodings: host.encodings, base64: host.base64,
      cookieStore: host.cookieStore, styleDeclarations: host.styleDeclarations)
    return JavaScriptCoreRealm(
      contextGroup: contextGroup, agent: agent, console: console, document: childHost,
      parent: parent)
  }
}
