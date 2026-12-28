import DOM
import ScriptEngineInterface

/// The events of the `script` elements the parser inserted, which the page runs itself and
/// fires through the bindings, their host's `scriptElementEvents` once installed.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#execute-the-script-element
extension DOMBindings: ScriptElementEvents {
  /// Fires `error` at `element` in a task, or at once in a realm with no timers. Nothing
  /// reads the tree before the task, so the page may fire it while the parser holds the tree.
  func fireError(at element: NodeID) {
    guard let timers = host.timers else {
      return fireScriptEvent(at: element, loaded: false)
    }
    _ = timers.startTimer(timeout: 0, isRepeating: false) { [weak self] in
      self?.fireScriptEvent(at: element, loaded: false)
    }
  }
}
