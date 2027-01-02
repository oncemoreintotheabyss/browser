import JavaScriptCore
import ScriptEngineInterface

/// One `JSContext`, set up as a window's realm: `window` and `self` name the global object,
/// `console` writes to the realm's sink, and, with a document, the DOM bindings reach the
/// page through it. Without one, `document` is null.
@MainActor
final class JavaScriptCoreRealm: ScriptRealm {
  let context: JSContext

  /// The DOM bindings over the page's document, if the realm has one.
  let bindings: DOMBindings?

  /// A realm whose window is an iframe's when `parent` is the window that holds the iframe,
  /// and a top-level window's otherwise. An iframe's window is made with its iframe's
  /// `windowProxy`, which then forwards to it. `agent` is the object every realm of the
  /// engine shares, where the bindings keep what makes an object a platform object of its
  /// interface, so that one realm's objects pass another's brand checks. `navigatesFrame`
  /// navigates an iframe's window's iframe, or an auxiliary window, to a URL, when its
  /// `location` is set. An auxiliary window has its `opener`, and `closesWindow` closes it.
  /// `navigable` is the place of an iframe's or an auxiliary window; a page's own is new.
  init(
    contextGroup: JSContextGroupRef,
    agent: JSValue,
    console: @escaping ConsoleSink,
    document: DocumentHost?,
    navigable: Navigable? = nil,
    parent: JSValue? = nil,
    windowProxy: JSValue? = nil,
    opener: JSValue? = nil,
    navigatesFrame: (@MainActor (NavigationRequest) -> Void)? = nil,
    closesWindow: (@MainActor () -> Void)? = nil
  ) {
    let context = WindowGlobal.makeContext(sharing: contextGroup)
    self.context = context
    let childWindows = ChildWindows(contextGroup: contextGroup, agent: agent, console: console)
    bindings = document.map { DOMBindings(host: $0, context: context, childWindows: childWindows) }
    bindings?.navigable = navigable ?? Navigable()
    bindings?.navigable?.bindings = bindings
    bindings?.navigatesFrame = navigatesFrame
    bindings?.closesWindow = closesWindow
    let runsScript: @MainActor (ScriptSource) -> Void = { [weak self] script in
      // The exception is reported at the window as the script ends; no one else wants it.
      try? self?.runClassicScript(script)
    }
    bindings?.runsScript = runsScript
    WindowGlobal.install(in: context, window: windowProxy ?? context.globalObject)
    ConsoleObject.install(in: context, sink: console)
    if let bindings {
      bindings.shared.setValue(agent, forProperty: "agent")
      if let windowProxy { bindings.shared.setValue(windowProxy, forProperty: "windowProxy") }
      if let opener { bindings.shared.setValue(opener, forProperty: "openerWindow") }
      bindings.install()
      if let parent { bindings.shared.setValue(parent, forProperty: "parentWindow") }
    } else {
      context.globalObject.setObject(NSNull(), forKeyedSubscript: "document" as NSString)
    }
  }

  /// Detaches the window from the iframe that held it: it has no parent or top any more,
  /// and its own iframes lose their windows too. Its scripts still run.
  func detach() {
    bindings?.detach()
  }

  /// Unloads the window's document and its iframes' documents, as removing its iframe does.
  func unload() {
    bindings?.unload()
  }

  /// Stops the fetches of the window's document and of its iframes' documents.
  func stopFetches() {
    bindings?.stopFetches()
  }

  /// Evaluates through the C API, the only one that takes the line the source starts on, so
  /// an inline script's errors give lines of the document. With a document, an uncaught
  /// exception is also reported at the window, as HTML's "report an exception" asks, before
  /// it is thrown to the caller.
  func runClassicScript(_ script: ScriptSource) throws(ScriptError) {
    guard let bindings else { return try evaluate(script) }
    try bindings.asEntry { () throws(ScriptError) in
      try bindings.running(script.element) { () throws(ScriptError) in try evaluate(script) }
    }
  }

  private func evaluate(_ script: ScriptSource) throws(ScriptError) {
    bindings?.willRunScript()
    let text = JSStringCreateWithCFString(script.text as CFString)
    let url = JSStringCreateWithCFString(script.url as CFString)
    defer {
      JSStringRelease(text)
      JSStringRelease(url)
    }
    var exception: JSValueRef?
    _ = JSEvaluateScript(
      context.jsGlobalContextRef, text, nil, url, Int32(clamping: script.startLine), &exception)
    guard let exception, let value = JSValue(jsValueRef: exception, in: context) else { return }
    bindings?.report(value)
    throw ScriptError(exception: value)
  }
}

extension ScriptError {
  /// An uncaught exception as plain data. JavaScriptCore puts `line`, `column`, and
  /// `sourceURL` on the error objects it throws; a thrown value that is not an error has
  /// only its string.
  init(exception: JSValue) {
    self.init(
      message: exception.toString() ?? "",
      url: Self.string(exception, "sourceURL"),
      line: Self.integer(exception, "line"),
      column: Self.integer(exception, "column")
    )
  }

  private static func string(_ exception: JSValue, _ name: String) -> String? {
    guard exception.isObject, let value = exception.forProperty(name), value.isString else {
      return nil
    }
    return value.toString()
  }

  private static func integer(_ exception: JSValue, _ name: String) -> Int? {
    guard exception.isObject, let value = exception.forProperty(name), value.isNumber else {
      return nil
    }
    return Int(value.toInt32())
  }
}
