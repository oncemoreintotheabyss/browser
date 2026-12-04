import Testing

@testable import EventLoop

/// A loop with a fake engine on a manual clock.
func makeLoop(clock: ManualClock = ManualClock()) -> WindowEventLoop<FakeEngine> {
  WindowEventLoop(engine: FakeEngine(), clock: clock)
}

/// Host steps that log `entry` through the engine.
func logStep(_ entry: String) -> TaskSteps<FakeEngine> {
  { loop in loop.engine.log.append(entry) }
}

@Suite struct TaskQueueTests {
  @Test func runsTasksInTheOrderTheyWereQueuedAcrossSources() {
    var loop = makeLoop()
    loop.context.queueTask(on: .networking, document: nil, steps: logStep("network 1"))
    loop.context.queueTask(on: .domManipulation, document: nil, steps: logStep("dom"))
    loop.context.queueTask(on: .networking, document: nil, steps: logStep("network 2"))
    while loop.runNextTask() {}
    #expect(loop.engine.log == ["network 1", "dom", "network 2"])
  }

  @Test func runsOneTaskAtATime() {
    var loop = makeLoop()
    loop.context.queueTask(on: .networking, document: nil, steps: logStep("first"))
    loop.context.queueTask(on: .networking, document: nil, steps: logStep("second"))
    let ranFirst = loop.runNextTask()
    #expect(ranFirst)
    #expect(loop.engine.log == ["first"])
    let ranSecond = loop.runNextTask()
    let ranThird = loop.runNextTask()
    #expect(ranSecond)
    #expect(!ranThird)
    #expect(loop.engine.log == ["first", "second"])
  }

  @Test func aTaskWhoseDocumentIsNotFullyActiveWaitsWithoutBlockingItsQueue() {
    var loop = makeLoop()
    let inactive = loop.context.addDocument(fullyActive: false)
    let active = loop.context.addDocument()
    loop.context.queueTask(on: .networking, document: inactive, steps: logStep("inactive"))
    loop.context.queueTask(on: .networking, document: active, steps: logStep("active"))
    while loop.runNextTask() {}
    #expect(loop.engine.log == ["active"])
    #expect(!loop.context.hasRunnableTask)
    loop.context.setFullyActive(true, document: inactive)
    #expect(loop.context.hasRunnableTask)
    while loop.runNextTask() {}
    #expect(loop.engine.log == ["active", "inactive"])
  }

  @Test func aTaskQueuedByATaskRunsAfterTheTasksAlreadyQueued() {
    var loop = makeLoop()
    loop.context.queueTask(on: .networking, document: nil) { loop in
      loop.engine.log.append("first")
      loop.context.queueTask(on: .networking, document: nil, steps: logStep("queued by first"))
    }
    loop.context.queueTask(on: .domManipulation, document: nil, steps: logStep("second"))
    while loop.runNextTask() {}
    #expect(loop.engine.log == ["first", "second", "queued by first"])
  }
}
