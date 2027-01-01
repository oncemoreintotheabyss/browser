import JavaScriptCore

/// Calls into the page from the host: a timer firing, a fetch answering.
///
/// JavaScriptCore drains its microtask queue when a call from the host returns, so a task's
/// steps that must be followed by a microtask checkpoint are left by the bindings as pending
/// steps (`bindings.runTaskSteps`), and the host runs them one call at a time after the task:
/// HTML's "clean up after running script" after each event listener a binding fires.
///
/// https://html.spec.whatwg.org/multipage/webappapis.html#clean-up-after-running-script
extension DOMBindings {
  func callFromHost(_ function: JSValue, withArguments arguments: [Any]) {
    asEntry {
      shared.invokeMethod("runFromHost", withArguments: [function, arguments])
      while shared.invokeMethod("runPendingStep", withArguments: []).toBool() {}
    }
  }

  /// Runs `body` with this realm's window as the entry window that every realm of the engine
  /// shares (`agent.entryWindow`), restoring the one before after, microtasks included.
  /// `postMessage()` takes it as its message's source: HTML's incumbent realm, approximated by
  /// the realm the host called into, since JavaScriptCore does not say which realm called a
  /// function.
  ///
  /// https://html.spec.whatwg.org/multipage/webappapis.html#incumbent
  func asEntry<Result, Failure: Error>(
    _ body: () throws(Failure) -> Result
  ) throws(Failure) -> Result {
    takeOverReplacedWindow()
    let agent = shared.forProperty("agent")
    let outer = agent?.forProperty("entryWindow")
    agent?.setValue(window, forProperty: "entryWindow")
    defer { agent?.setValue(outer, forProperty: "entryWindow") }
    return try body()
  }

  /// The object that stands for this realm's window in every realm: the `WindowProxy` of
  /// its iframe, or its global object when it is a top-level window's.
  var window: JSValue {
    shared.forProperty("window") ?? context.globalObject
  }
}
