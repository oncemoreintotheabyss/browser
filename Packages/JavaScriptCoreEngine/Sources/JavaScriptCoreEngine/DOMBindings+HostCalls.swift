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
    shared.invokeMethod("runFromHost", withArguments: [function, arguments])
    while shared.invokeMethod("runPendingStep", withArguments: []).toBool() {}
  }
}
