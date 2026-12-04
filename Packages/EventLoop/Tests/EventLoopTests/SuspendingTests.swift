import Testing

@testable import EventLoop

@Suite struct SuspendingTests {
  @Test func spinningLetsOtherTasksRunUntilTheGoalIsMet() {
    var host = makeHost()
    host.loop.context.queueTask(on: .domManipulation, document: nil) { loop in
      loop.engine.log.append("before")
      loop.context.queueMicrotask(.steps(logStep("microtask")))
      loop.spin(until: { loop in loop.engine.log.contains("other") }, then: logStep("after"))
    }
    host.loop.context.queueTask(on: .networking, document: nil, steps: logStep("other"))
    host.loop.context.queueTask(
      on: .networking, document: nil, steps: logStep("queued before the goal"))
    host.runUntilIdle()
    #expect(
      host.loop.engine.log == ["before", "microtask", "other", "queued before the goal", "after"])
  }

  @Test func theContinuationRunsOnTheSpinningTasksSource() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    host.loop.context.queueTask(on: .networking, document: document) { loop in
      let continuation: TaskSteps<FakeEngine> = { loop in
        let source = loop.context.currentlyRunningTask?.source
        loop.engine.log.append("after, on \(source?.name ?? "nothing")")
      }
      loop.spin(until: { _ in true }, then: continuation)
    }
    host.runUntilIdle()
    #expect(host.loop.engine.log == ["after, on networking"])
  }

  @Test func pausingStopsOtherTasksUntilTheGoalIsMet() {
    var steps = RenderingSteps<FakeEngine>()
    steps.updateTheRenderingOrUserInterface = { _, loop in loop.engine.log.append("paint") }
    var host = DeterministicHost(engine: FakeEngine(), renderingSteps: steps)
    _ = host.loop.context.addDocument()
    host.loop.context.queueTask(on: .userInteraction, document: nil) { loop in
      loop.engine.log.append("alert")
      let continuation: TaskSteps<FakeEngine> = { loop in
        loop.engine.log.append("after alert")
        loop.context.queueMicrotask(.steps(logStep("microtask")))
      }
      loop.pause(until: { loop in loop.engine.log.contains("dismissed") }, then: continuation)
    }
    host.loop.context.queueTask(on: .networking, document: nil, steps: logStep("other"))
    host.runUntilIdle()
    #expect(host.loop.engine.log == ["alert", "paint"])
    #expect(host.loop.context.isPaused)
    host.loop.engine.log.append("dismissed")
    host.runUntilIdle()
    #expect(
      host.loop.engine.log == ["alert", "paint", "dismissed", "after alert", "microtask", "other"])
  }

  @Test func timersCompleteWhilePausedButTheirTasksWait() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    _ = host.loop.context.setTimeout(logging("timeout"), timeout: 5, document: document)
    host.loop.context.queueTask(on: .userInteraction, document: nil) { loop in
      loop.pause(until: { loop in loop.context.now >= .milliseconds(10) }, then: logStep("resumed"))
    }
    host.advance(by: .milliseconds(9))
    #expect(host.loop.engine.log.isEmpty)
    host.advance(by: .milliseconds(1))
    #expect(host.loop.engine.log == ["resumed", "timeout"])
  }
}
