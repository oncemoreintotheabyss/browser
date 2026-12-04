import Testing

@testable import EventLoop

/// Cases from web-platform-tests `html/webappapis/timers/`, at commit
/// 3847dd981ae8d7de10c9750d25821f280e7ef2a0. Where the test waits on real
/// time, the host moves a manual clock instead, and "the test is done"
/// becomes a log entry that must come before the one that would fail it.
///
/// Not ported: `arguments.html` (extra arguments are bound into the engine's
/// callback, so the loop never sees them), `evil-spec-example.any.js` (Web IDL
/// conversion, which happens before the timer initialization steps), the
/// cross-realm and detached-iframe cases (realms and browsing contexts are
/// not modelled), and `errors.html`'s string handlers (compiling a string is
/// the engine's).
@Suite struct WPTTimerTests {
  /// zero-settimeout.any.js: a 0 ms timeout is not clamped to 1 ms.
  @Test func aZeroTimeoutIsNotClampedToOneMillisecond() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    _ = host.loop.context.setTimeout(logging("2ms"), timeout: 2, document: document)
    _ = host.loop.context.setTimeout(logging("1ms"), timeout: 1, document: document)
    _ = host.loop.context.setTimeout(logging("0ms"), timeout: 0, document: document)
    host.advance(by: .milliseconds(10))
    #expect(host.loop.engine.log == ["0ms", "1ms", "2ms"])
  }

  /// setinterval-settimeout-clamping.any.js, "setInterval(0) before
  /// setTimeout(0)".
  @Test func anIntervalSetFirstRunsBeforeATimeoutSetAfter() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let id = host.loop.context.setInterval(logging("interval"), timeout: 0, document: document)
    _ = host.loop.context.setTimeout(logging("timeout"), timeout: 0, document: document)
    host.runUntilIdle()
    _ = host.loop.context.clearTimer(id, document: document)
    #expect(host.loop.engine.log.prefix(2) == ["interval", "timeout"])
  }

  /// setinterval-settimeout-clamping.any.js, "setTimeout(0) before
  /// setInterval(0)".
  @Test func aTimeoutSetFirstRunsBeforeAnIntervalSetAfter() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    _ = host.loop.context.setTimeout(logging("timeout"), timeout: 0, document: document)
    let id = host.loop.context.setInterval(logging("interval"), timeout: 0, document: document)
    host.runUntilIdle()
    _ = host.loop.context.clearTimer(id, document: document)
    #expect(host.loop.engine.log.prefix(2) == ["timeout", "interval"])
  }

  /// negative-settimeout.any.js: a negative timeout is 0.
  @Test func aNegativeTimeoutIsZero() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    _ = host.loop.context.setTimeout(logging("done"), timeout: -100, document: document)
    _ = host.loop.context.setTimeout(logging("unreached"), timeout: 10, document: document)
    host.runUntilIdle()
    #expect(host.loop.engine.log == ["done"])
  }

  /// negative-setinterval.any.js: an interval with a negative timeout runs
  /// twenty times before a 1000 ms timeout.
  @Test func aNegativeIntervalRepeatsQuickly() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    _ = host.loop.context.setTimeout(logging("unreached"), timeout: 1000, document: document)
    _ = host.loop.context.setInterval(
      Self.counting(to: 20, document: document), timeout: -100, document: document)
    host.advance(by: .milliseconds(1000))
    #expect(host.loop.engine.log == ["done", "unreached"])
  }

  /// missing-timeout-setinterval.any.js: no interval is 0, so it runs twice
  /// before a 100 ms timeout.
  @Test func anIntervalWithNoTimeoutIsZero() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    _ = host.loop.context.setInterval(Self.counting(to: 2, document: document), document: document)
    _ = host.loop.context.setTimeout(logging("unreached"), timeout: 100, document: document)
    host.advance(by: .milliseconds(100))
    #expect(host.loop.engine.log == ["done", "unreached"])
  }

  /// type-long-settimeout.any.js and type-long-setinterval.any.js: Web IDL
  /// converts 2^32 to the `long` 0 before the timer initialization steps.
  @Test func aTimeoutOfTwoToTheThirtySecondIsZero() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let timeout = Int32(truncatingIfNeeded: Int64(1) << 32)
    _ = host.loop.context.setTimeout(logging("done"), timeout: timeout, document: document)
    _ = host.loop.context.setInterval(
      Self.counting(to: 1, document: document), timeout: timeout, document: document)
    _ = host.loop.context.setTimeout(logging("unreached"), timeout: 100, document: document)
    host.advance(by: .milliseconds(100))
    #expect(host.loop.engine.log == ["done", "done", "unreached"])
  }

  /// cleartimeout-clearinterval.any.js: either function clears either kind
  /// of timer.
  @Test func clearTimeoutAndClearIntervalClearEitherKind() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let timeout = host.loop.context.setTimeout(logging("timeout"), timeout: 0, document: document)
    let interval = host.loop.context.setInterval(
      logging("interval"), timeout: 0, document: document)
    _ = host.loop.context.clearTimer(timeout, document: document)
    _ = host.loop.context.clearTimer(interval, document: document)
    _ = host.loop.context.setTimeout(logging("done"), timeout: 100, document: document)
    host.advance(by: .milliseconds(100))
    #expect(host.loop.engine.log == ["done"])
  }

  /// clearinterval-from-callback.any.js: an interval that clears itself from
  /// its callback does not run again, and the engine gets its handler back.
  @Test func anIntervalClearedFromItsCallbackStops() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let interval = callback("interval") { engine, context, _ throws(FakeException) in
      engine.log.append("interval")
      if let handler = context.clearTimer(1, document: document) {
        engine.release(handler)
      }
      _ = context.setInterval(logging("done"), timeout: 750, document: document)
    }
    let id = host.loop.context.setInterval(interval, timeout: 500, document: document)
    #expect(id == 1)
    host.advance(by: .milliseconds(1250))
    #expect(host.loop.engine.log == ["interval", "done"])
    #expect(host.loop.engine.released == ["interval"])
  }

  /// settimeout-setinterval-handles.html: handles are integers above zero,
  /// distinct across setTimeout and setInterval.
  @Test func timeoutsAndIntervalsShareOneSetOfHandles() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let handles = [
      host.loop.context.setTimeout(logging("unreached"), document: document),
      host.loop.context.setInterval(logging("unreached"), document: document),
      host.loop.context.setTimeout(logging("unreached"), document: document),
      host.loop.context.setInterval(logging("unreached"), document: document),
    ]
    #expect(handles.allSatisfy { $0 > 0 })
    #expect(Set(handles).count == 4)
  }

  /// errors.html, the function-argument cases: what the handler throws is
  /// reported, and an interval goes on.
  @Test func whatAHandlerThrowsIsReportedAndAnIntervalGoesOn() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let throwing = callback("throwing") { _, _, _ throws(FakeException) in
      throw FakeException(message: "test4")
    }
    _ = host.loop.context.setTimeout(
      callback("throwing") { _, _, _ throws(FakeException) in
        throw FakeException(message: "test2")
      }, timeout: 10, document: document)
    _ = host.loop.context.setInterval(throwing, timeout: 10, document: document)
    host.advance(by: .milliseconds(20))
    #expect(host.loop.engine.log == ["report test2", "report test4", "report test4"])
  }

  /// timer-nesting-not-inherited-in-microtask.html: past the nesting level
  /// where timeouts are clamped to 4 ms, a timer set from a microtask is not
  /// nested, so its 1 ms timeout stands.
  @Test func aTimerSetInAMicrotaskDoesNotInheritTheNestingLevel() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    _ = host.loop.context.setTimeout(
      Self.rescheduling(count: 1, document: document), timeout: 8, document: document)
    host.advance(by: .milliseconds(200))
    let delays = host.loop.engine.log.filter { $0.hasPrefix("delay") }
    #expect(delays.count == 10)
    #expect(delays.allSatisfy { $0 == "delay \(Duration.milliseconds(1))" })
  }

  /// `rescheduleTimeout` of timer-nesting-not-inherited-in-microtask.html:
  /// after the fifth call, each call queues a microtask that sets a 1 ms
  /// timeout and logs how long it took; every call sets the next one 8 ms on.
  static func rescheduling(count: Int, document: DocumentID) -> FakeCallback {
    callback("rescheduleTimeout") { _, context, _ throws(FakeException) in
      guard count <= 15 else { return }
      if count > 5 {
        context.queueMicrotask(
          .steps { loop in
            let scheduledAt = loop.context.now
            let check = callback("check") { engine, context, _ throws(FakeException) in
              engine.log.append("delay \(context.now - scheduledAt)")
            }
            _ = loop.context.setTimeout(check, timeout: 1, document: document)
          })
      }
      _ = context.setTimeout(
        rescheduling(count: count + 1, document: document), timeout: 8, document: document)
    }
  }

  /// An interval handler that logs "done" the `count`th time it runs and
  /// then clears the interval (which is the document's only interval, ID 1
  /// or 2 here, so it clears whichever is itself).
  static func counting(to count: Int, document: DocumentID) -> FakeCallback {
    var calls = 0
    return callback("counting") { engine, context, _ throws(FakeException) in
      calls += 1
      guard calls == count else { return }
      engine.log.append("done")
      for id in context.documents[document]?.timers.keys.sorted() ?? []
      where context.documents[document]?.timers[id]?.repeats == true {
        _ = context.clearTimer(id, document: document)
      }
    }
  }
}
