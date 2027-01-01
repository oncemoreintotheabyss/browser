import DOM
import ScriptEngineInterface

/// The `script` elements a script inserts, which the bindings hand the page's
/// ``ScriptElementLoading`` as they become connected, and the "already started" flag that
/// keeps every other one from running.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#script-processing-model
extension DOMBindings {
  func installScriptFunctions() {
    // `currentScript(document)`: the running script's element, when it is in that document.
    define("currentScript") { [unowned self] arguments in
      let dom = self.host.tree.dom
      guard let element = self.currentScript, let document = arguments.node(0),
        dom.nodeDocument(of: element) == document
      else { return .node(nil) }
      return .node(element)
    }
  }

  /// Runs `body` with `element` as the current script, as "execute the script element" sets
  /// `currentScript` for a classic script and then restores it; a script no element runs
  /// leaves it as it was.
  ///
  /// https://html.spec.whatwg.org/multipage/scripting.html#execute-the-script-element
  func running<Result, Failure: Error>(
    _ element: NodeID?, _ body: () throws(Failure) -> Result
  ) throws(Failure) -> Result {
    guard let element else { return try body() }
    let outer = currentScript
    currentScript = element
    defer { currentScript = outer }
    return try body()
  }

  /// Called when a script first meets a `script` element (its wrapper is made): from here on,
  /// mutations look for scripts to prepare. The scripts already in the document are the
  /// parser's, so they have already started.
  func noteScriptElement() {
    guard !mayHaveInsertedScripts else { return }
    mayHaveInsertedScripts = true
    markParserInsertedScriptsStarted()
  }

  /// Marks the scripts in the document as already started. Called before each script runs:
  /// any script the document holds that was not handed to the page is one the parser
  /// inserted, and the page runs those itself.
  func markParserInsertedScriptsStarted() {
    guard mayHaveInsertedScripts, let document = host.document else { return }
    markScriptsStarted(in: document)
  }

  /// Marks `root`, when it is a `script` element, and the `script` elements under it as
  /// already started: those that `innerHTML`, `DOMParser`, or cloning made.
  func markScriptsStarted(in root: NodeID) {
    startedScripts.formUnion(scriptElements(in: root))
  }

  /// Hands the page each `script` element connected to the document that has not already
  /// started, in tree order, as HTML's "prepare the script element" begins when one becomes
  /// connected. Every mutation that can connect an element calls this.
  ///
  /// https://html.spec.whatwg.org/multipage/scripting.html#script-processing-model:becomes-connected
  func updateScripts() {
    guard mayHaveInsertedScripts, let scripts = host.scripts, let document = host.document
    else { return }
    for element in scriptElements(in: document) where !startedScripts.contains(element) {
      startedScripts.insert(element)
      switch preparedScriptText(of: element) {
      case .blocked: continue
      case .childText: scripts.prepareScript(preparation(for: element), in: host)
      case .replaced(let text):
        scripts.prepareScript(preparation(for: element, sourceText: text), in: host)
      }
    }
  }

  private func preparation(for element: NodeID, sourceText: String? = nil)
    -> ScriptElementPreparation
  {
    let sourceURL = scriptSourceURL(of: element)
    return ScriptElementPreparation(
      element: element, sourceURL: sourceURL, sourceText: sourceText,
      blobURLEntry: sourceURL.flatMap { blobURLEntry(of: $0) },
      run: { [weak self] script in
        var script = script
        script.element = element
        self?.runsScript?(script)
      },
      finish: { [weak self] in self?.fireScriptEvent(at: element, loaded: $0) })
  }

  /// The element's `src` parsed against its document's base URL; nil when it has none, or
  /// when it does not parse.
  private func scriptSourceURL(of element: NodeID) -> String? {
    let dom = host.tree.dom
    guard let src = dom.attribute("src", of: element), let urls = host.urls else { return nil }
    let base = Self.baseURL(of: element, in: host)
    return urls.parse(src, base: base)?.href
  }

  private func scriptElements(in root: NodeID) -> [NodeID] {
    let dom = host.tree.dom
    let below = dom.elements(withLocalName: "script", namespace: .htmlNamespace, in: root)
    let isScript =
      dom.localName(of: root) == "script" && dom.namespaceURI(of: root) == .htmlNamespace
    return isScript ? [root] + below : below
  }

  func fireScriptEvent(at element: NodeID, loaded: Bool) {
    // The page fires it from outside any script, so the listeners, and the microtasks after
    // them, run with this window as the entry one.
    _ = asEntry {
      shared.invokeMethod(
        "fireScriptEvent", withArguments: [handle(for: element), loaded ? "load" : "error"])
    }
  }
}
