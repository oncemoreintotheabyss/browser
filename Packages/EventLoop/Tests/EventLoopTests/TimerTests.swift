import Testing

@testable import EventLoop

/// A host with a fake engine on a manual clock.
func makeHost() -> DeterministicHost<FakeEngine> {
  DeterministicHost(engine: FakeEngine())
}

/// Host steps that run `body` as script, the way a classic script element's
/// task would.
func script(_ body: @escaping FakeScript) -> TaskSteps<FakeEngine> {
  { loop in loop.invoke(callback("script", body)) }
}

@Suite struct TimerTests {
  @Test func aTimeoutRunsOnceItsTimeHasPassed() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    host.loop.context.queueTask(
      on: .domManipulation, document: document,
      steps: script { _, context, _ throws(FakeException) in
        _ = context.setTimeout(logging("timeout"), timeout: 10, document: document)
      })
    host.advance(by: .milliseconds(9))
    #expect(host.loop.engine.log.isEmpty)
    host.advance(by: .milliseconds(1))
    #expect(host.loop.engine.log == ["timeout"])
    #expect(host.loop.engine.released == ["timeout"])
    #expect(host.loop.nextTimerDeadline == nil)
  }

  @Test func anIntervalRepeatsUntilCleared() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let id = host.loop.context.setInterval(logging("tick"), timeout: 10, document: document)
    host.advance(by: .milliseconds(35))
    #expect(host.loop.engine.log == ["tick", "tick", "tick"])
    let handler = host.loop.context.clearTimer(id, document: document)
    #expect(handler?.name == "tick")
    host.advance(by: .milliseconds(100))
    #expect(host.loop.engine.log.count == 3)
  }

  @Test func timersDueAtTheSameTimeRunInTheOrderTheyStarted() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    _ = host.loop.context.setTimeout(logging("ten from zero"), timeout: 10, document: document)
    host.advance(by: .milliseconds(5))
    _ = host.loop.context.setTimeout(logging("five from five"), timeout: 5, document: document)
    _ = host.loop.context.setTimeout(logging("also five from five"), timeout: 5, document: document)
    host.advance(by: .milliseconds(5))
    #expect(host.loop.engine.log == ["ten from zero", "five from five", "also five from five"])
  }

  @Test func aTimerWaitsOnlyWhileItsDocumentIsFullyActive() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    _ = host.loop.context.setTimeout(logging("timeout"), timeout: 10, document: document)
    host.advance(by: .milliseconds(6))
    host.loop.context.setFullyActive(false, document: document)
    #expect(host.loop.nextTimerDeadline == nil)
    host.advance(by: .milliseconds(100))
    host.loop.context.setFullyActive(true, document: document)
    #expect(host.loop.nextTimerDeadline == .milliseconds(110))
    host.advance(by: .milliseconds(3))
    #expect(host.loop.engine.log.isEmpty)
    host.advance(by: .milliseconds(1))
    #expect(host.loop.engine.log == ["timeout"])
  }

  @Test func timerTasksWaitWhileTheirDocumentIsNotFullyActive() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    _ = host.loop.context.setTimeout(logging("timeout"), timeout: 0, document: document)
    host.loop.context.completeDueTimeouts()
    host.loop.context.setFullyActive(false, document: document)
    host.runUntilIdle()
    #expect(host.loop.engine.log.isEmpty)
    host.loop.context.setFullyActive(true, document: document)
    host.runUntilIdle()
    #expect(host.loop.engine.log == ["timeout"])
  }

  @Test func aClearedTimerWhoseTaskIsAlreadyQueuedDoesNotRun() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let id = host.loop.context.setTimeout(logging("cleared"), timeout: 0, document: document)
    host.loop.context.completeDueTimeouts()
    _ = host.loop.context.clearTimer(id, document: document)
    host.runUntilIdle()
    #expect(host.loop.engine.log.isEmpty)
  }

  @Test func aTimerInAnUnknownDocumentIsNotSet() {
    var host = makeHost()
    let id = host.loop.context.setTimeout(logging("lost"), document: DocumentID(number: 99))
    #expect(id == 0)
  }

  @Test func timeoutsNestedMoreThanFiveDeepAreClampedToFourMilliseconds() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    _ = host.loop.context.setTimeout(Self.nesting(depth: 1, document: document), document: document)
    host.advance(by: .milliseconds(20))
    let expected = [0, 0, 0, 0, 0, 0, 4, 8].enumerated().map { depth, milliseconds in
      "depth \(depth + 1) at \(Duration.milliseconds(milliseconds))"
    }
    #expect(host.loop.engine.log == expected)
  }

  @Test func anIntervalKeepsItsNestingLevelWhenItsCallbackQueuesAMicrotask() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let tick = callback("tick") { engine, context, _ throws(FakeException) in
      engine.log.append("tick at \(context.now)")
      context.queueMicrotask(.steps { _ in })
    }
    _ = host.loop.context.setInterval(tick, timeout: 0, document: document)
    host.advance(by: .milliseconds(8))
    let expected = [0, 0, 0, 0, 0, 0, 4, 8].map { "tick at \(Duration.milliseconds($0))" }
    #expect(host.loop.engine.log == expected)
  }

  /// A handler that logs its depth and the time, and sets a 0 ms timeout one
  /// deeper, eight deep.
  static func nesting(depth: Int, document: DocumentID) -> FakeCallback {
    callback("depth \(depth)") { engine, context, _ throws(FakeException) in
      engine.log.append("depth \(depth) at \(context.now)")
      guard depth < 8 else { return }
      _ = context.setTimeout(nesting(depth: depth + 1, document: document), document: document)
    }
  }

  @Test func runStepsAfterATimeoutCompletesByQueuingATask() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    host.loop.context.runStepsAfterTimeout(document: document, milliseconds: 5) { context in
      context.queueTask(on: .javaScriptEngine, document: document, steps: logStep("job"))
    }
    _ = host.loop.context.setTimeout(logging("timer"), timeout: 5, document: document)
    host.advance(by: .milliseconds(5))
    #expect(host.loop.engine.log == ["job", "timer"])
  }

  @Test func idsAreReusedOnlyAfterTheirTimerIsGone() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    host.loop.context.documents[document]?.lastTimerID = Int32.max - 1
    let last = host.loop.context.setTimeout(logging("a"), document: document)
    let wrapped = host.loop.context.setTimeout(logging("b"), document: document)
    #expect(last == Int32.max)
    #expect(wrapped == 1)
  }
}
