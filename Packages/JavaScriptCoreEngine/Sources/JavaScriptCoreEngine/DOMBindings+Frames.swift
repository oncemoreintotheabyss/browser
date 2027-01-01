import DOM
import ScriptEngineInterface

/// Native functions for the windows of the document's iframes, and the steps that keep them
/// in step with the tree after a mutation.
///
/// https://html.spec.whatwg.org/multipage/iframe-embed-object.html#the-iframe-element
extension DOMBindings {
  func installFrameFunctions() {
    define("contentWindow") { [unowned self] arguments in
      .object(arguments.node(0).flatMap { self.childWindows.window(of: $0) })
    }
    define("frameCount") { [unowned self] _ in .number(self.childWindows.count) }
    // `stopChildWindows()`: stops the fetches of the iframes' documents.
    define("stopChildWindows") { [unowned self] _ in
      self.childWindows.stopAll()
      return .nothing
    }
    define("frameAt") { [unowned self] arguments in
      let index = arguments.values.first.map { Int($0.toInt32()) } ?? -1
      return .object(self.childWindows.window(at: index))
    }
    // `navigateFrame(url, referrerPolicy, contentType, body, isFromDocument)`: navigates this
    // window's iframe, or this auxiliary window, to `url`, its request with `referrerPolicy`
    // when there is one, posting `body` when there is one, and from this window's document
    // when `isFromDocument`; false for a top-level window.
    define("navigateFrame") { [unowned self] arguments in
      guard let navigatesFrame else { return .boolean(false) }
      var request = arguments.navigation(from: 0)
      if arguments.boolean(4) { request.client = host.resourceClient }
      navigatesFrame(request)
      return .boolean(true)
    }
    // `navigateNamedFrame(name, url, referrerPolicy)`: navigates the window of the document's
    // first iframe, in tree order, whose `name` is `name`, to `url`; false when no iframe with
    // a window has that name.
    define("navigateNamedFrame") { [unowned self] arguments in
      .boolean(navigateFrame(named: arguments.string(0), to: arguments.navigation(from: 1)))
    }
  }

  /// Navigates the window of the first iframe of the document named `name` as `request`
  /// asks, and returns whether there was one: the child navigable a hyperlink's `target` chooses.
  ///
  /// https://html.spec.whatwg.org/multipage/document-sequences.html#the-rules-for-choosing-a-navigable
  private func navigateFrame(named name: String, to request: NavigationRequest) -> Bool {
    guard !name.isEmpty, let document = host.document else { return false }
    let dom = host.tree.dom
    let frames = dom.elements(withLocalName: "iframe", namespace: .htmlNamespace, in: document)
    let named = frames.first {
      dom.attribute("name", of: $0) == name && childWindows.window(of: $0) != nil
    }
    guard let named else { return false }
    navigateFrame(of: named, to: request)
    return true
  }

  /// Navigates `element`'s window as `request` asks, for its `location` or a hyperlink, when
  /// the iframe still has a window.
  ///
  /// https://html.spec.whatwg.org/multipage/nav-history-apis.html#location-object-navigate
  func navigateFrame(of element: NodeID, to request: NavigationRequest) {
    guard childWindows.window(of: element) != nil else { return }
    navigate(
      element, to: .url(request.url), isInitialInsertion: false,
      request: request)
  }

  /// Gives each newly connected iframe its window and processes its attributes, as HTML's
  /// iframe post-connection steps do, and detaches the windows of iframes no longer
  /// connected. Every mutation that can connect or remove an element calls this.
  ///
  /// https://html.spec.whatwg.org/multipage/iframe-embed-object.html#the-iframe-element:html-element-post-connection-steps
  func updateFrames() {
    let added = childWindows.update(parent: self)
    if childWindows.indexedCount != childWindows.count {
      childWindows.indexedCount = childWindows.count
      shared.invokeMethod("refreshFrameIndices", withArguments: [childWindows.count])
    }
    for element in added {
      processFrameAttributes(of: element, isInitialInsertion: true)
    }
  }

  /// Gives the iframes the parser inserted since the last script ran their windows. The
  /// parser does not tell the bindings when it inserts an element, so they look before each
  /// script runs: an iframe gets its window, and starts its navigation, at the next script
  /// rather than as it is inserted.
  func updateParserInsertedFrames() {
    if !childWindows.mayHaveFrames, let document = host.document {
      let frames = host.tree.dom.elements(
        withLocalName: "iframe", namespace: .htmlNamespace, in: document)
      childWindows.mayHaveFrames = !frames.isEmpty
    }
    updateFrames()
  }

  /// Navigates a connected iframe's window again when its `src` is set or its `srcdoc` set or
  /// removed.
  ///
  /// https://html.spec.whatwg.org/multipage/iframe-embed-object.html#the-iframe-element:process-the-iframe-attributes-2
  func frameAttributeChanged(_ name: String, of element: NodeID, isRemoval: Bool) {
    guard childWindows.window(of: element) != nil else { return }
    guard name == "srcdoc" || (name == "src" && !isRemoval) else { return }
    processFrameAttributes(of: element, isInitialInsertion: false)
  }

  /// Navigates the iframe's window to its `srcdoc` or `src` through the page's
  /// ``FrameLoading``. An iframe whose URL is about:blank, or whose page loads no frames,
  /// keeps its initial about:blank document, and fires its `load` on first insertion.
  ///
  /// https://html.spec.whatwg.org/multipage/iframe-embed-object.html#process-the-iframe-attributes
  private func processFrameAttributes(of element: NodeID, isInitialInsertion: Bool) {
    navigate(element, to: frameSource(of: element), isInitialInsertion: isInitialInsertion)
  }

  /// Navigates the iframe's window to `source` through the page's ``FrameLoading``.
  private func navigate(
    _ element: NodeID, to source: FrameSource, isInitialInsertion: Bool,
    request: NavigationRequest? = nil
  ) {
    guard let frames = host.frames, source != .url("about:blank") else {
      childWindows.endNavigation(of: element)
      if isInitialInsertion { fireFrameLoad(at: element) }
      return
    }
    let number = childWindows.beginNavigation(of: element)
    let navigation = FrameNavigation(
      makeWindow: { [weak self] in
        guard let self, childWindows.isCurrent(number, of: element) else { return nil }
        return childWindows.replaceWindow(of: element, parent: self)
      },
      finish: { [weak self] in
        guard let self, childWindows.isCurrent(number, of: element) else { return }
        childWindows.endNavigation(of: element)
        fireFrameLoad(at: element)
      },
      sandboxesOrigin: sandboxesOrigin(element), client: request?.client ?? host.resourceClient,
      referrerPolicy: request?.referrerPolicy ?? "", blobURLEntry: blobURLEntry(of: source),
      post: request?.post)
    frames.loadFrame(source, navigation: navigation)
  }

  /// The blob a navigation's `blob:` URL names; nil for any other source.
  private func blobURLEntry(of source: FrameSource) -> ResourceBlob? {
    guard case .url(let url) = source else { return nil }
    return blobURLEntry(of: url)
  }

  /// Whether the iframe's `sandbox` attribute sets the sandboxed origin browsing context
  /// flag: it is there, and its tokens do not include `allow-same-origin`, compared ASCII
  /// case-insensitively.
  ///
  /// https://html.spec.whatwg.org/multipage/browsers.html#parse-a-sandboxing-directive
  private func sandboxesOrigin(_ element: NodeID) -> Bool {
    guard let sandbox = host.tree.dom.attribute("sandbox", of: element) else { return false }
    let tokens = sandbox.split { " \t\n\r\u{0C}".contains($0) }
    return !tokens.contains { $0.lowercased() == "allow-same-origin" }
  }

  /// The iframe's `srcdoc`, or its `src` resolved against its document's base URL: about:blank
  /// when it has none, or it is empty or does not parse.
  ///
  /// https://html.spec.whatwg.org/multipage/iframe-embed-object.html#shared-attribute-processing-steps-for-iframe-and-frame-elements
  private func frameSource(of element: NodeID) -> FrameSource {
    let dom = host.tree.dom
    if let srcdoc = dom.attribute("srcdoc", of: element) { return .srcdoc(srcdoc) }
    guard let src = dom.attribute("src", of: element), !src.isEmpty,
      let document = host.document
    else { return .url("about:blank") }
    guard let urls = host.urls else { return .url(src) }
    let base = Self.baseURL(of: document, in: host)
    return .url(urls.parse(src, base: base)?.href ?? "about:blank")
  }

  private func fireFrameLoad(at element: NodeID) {
    // A frame's page finishes its load from outside any script, so the listeners, and the
    // microtasks after them, run with this window as the entry one.
    _ = asEntry { shared.invokeMethod("fireFrameLoad", withArguments: [handle(for: element)]) }
  }

  /// Unloads the window's document after its iframes' documents: `pagehide`, then `unload`,
  /// fire at the window from outside any script, so with this window as the entry one.
  ///
  /// https://html.spec.whatwg.org/multipage/document-lifecycle.html#unload-a-document-and-its-descendants
  func unload() {
    childWindows.unloadAll()
    _ = asEntry { shared.invokeMethod("unloadDocument", withArguments: []) }
  }

  /// Stops the fetches of the window's document after those of its iframes' documents, as
  /// `stop()` called in a window that holds this one's iframe does.
  ///
  /// https://html.spec.whatwg.org/multipage/document-lifecycle.html#abort-a-document-and-its-descendants
  func stopFetches() {
    childWindows.stopAll()
    shared.invokeMethod("stopFetches", withArguments: [])
  }

  /// Detaches the window: it has no parent or top, its `blob:` URLs are revoked, and its
  /// iframes' windows are detached too.
  func detach() {
    shared.setValue(true, forProperty: "detached")
    if shared.hasProperty("revokeOwnBlobURLs") {
      shared.invokeMethod("revokeOwnBlobURLs", withArguments: [])
    }
    childWindows.detachAll()
    if childWindows.indexedCount != 0 {
      childWindows.indexedCount = 0
      shared.invokeMethod("refreshFrameIndices", withArguments: [0])
    }
  }
}
