import JavaScriptCore

/// Native functions behind `setTimeout()` and `setInterval()`: the page's
/// ``TimerScheduling`` decides when a timer is due, and `Bindings/Timers.js` keeps the
/// handler and runs it.
///
/// https://html.spec.whatwg.org/multipage/timers-and-user-prompts.html#timers
extension DOMBindings {
  func installTimerFunctions() {
    define("hasTimers") { [unowned self] _ in .boolean(self.host.timers != nil) }
    define("startTimer") { [unowned self] arguments in
      guard let timers = self.host.timers, arguments.values.count > 2 else { return .number(0) }
      let run = arguments.values[2]
      let id = timers.startTimer(
        timeout: max(Int(arguments.values[0].toInt32()), 0),
        isRepeating: arguments.boolean(1),
        fire: { [weak self] in self?.callFromHost(run, withArguments: []) }
      )
      return .number(Int(id))
    }
    define("clearTimer") { [unowned self] arguments in
      guard let id = arguments.values.first?.toInt32() else { return .nothing }
      self.host.timers?.clearTimer(id)
      return .nothing
    }
  }
}
