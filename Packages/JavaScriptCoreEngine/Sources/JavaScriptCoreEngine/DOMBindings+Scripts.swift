import DOM
import ScriptEngineInterface

/// The `script` elements a script inserts, which the bindings hand the page's
/// ``ScriptElementLoading`` as they become connected, and the "already started" flag that
/// keeps every other one from running.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#script-processing-model
extension DOMBindings {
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
      scripts.prepareScript(preparation(for: element), in: host)
    }
  }

  private func preparation(for element: NodeID) -> ScriptElementPreparation {
    ScriptElementPreparation(
      element: element, sourceURL: scriptSourceURL(of: element),
      run: { [weak self] in self?.runsScript?($0) },
      finish: { [weak self] in self?.fireScriptEvent(at: element, loaded: $0) })
  }

  /// The element's `src` parsed against its document's base URL; nil when it has none, or
  /// when it does not parse.
  private func scriptSourceURL(of element: NodeID) -> String? {
    let dom = host.tree.dom
    guard let src = dom.attribute("src", of: element), let urls = host.urls else { return nil }
    let base = Self.baseURL(of: dom.nodeDocument(of: element), in: dom)
    return urls.parse(src, base: base)?.href
  }

  private func scriptElements(in root: NodeID) -> [NodeID] {
    let dom = host.tree.dom
    let below = dom.elements(withLocalName: "script", namespace: .htmlNamespace, in: root)
    let isScript =
      dom.localName(of: root) == "script" && dom.namespaceURI(of: root) == .htmlNamespace
    return isScript ? [root] + below : below
  }

  private func fireScriptEvent(at element: NodeID, loaded: Bool) {
    // The page fires it from outside any script, so the listeners, and the microtasks after
    // them, run with this window as the entry one.
    _ = asEntry {
      shared.invokeMethod(
        "fireScriptEvent", withArguments: [handle(for: element), loaded ? "load" : "error"])
    }
  }
}
