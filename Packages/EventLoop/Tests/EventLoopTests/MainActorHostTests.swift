import Testing

@testable import EventLoop

/// The host's scheduling, without its sleeping: `runReadyWork()` is called
/// directly, and only answers that do not depend on how long the test takes
/// are checked.
@MainActor
@Suite struct MainActorHostTests {
  @Test func runsReadyTasksAndHasNothingToWaitFor() {
    let host = MainActorHost(engine: FakeEngine(), frameInterval: nil)
    host.loop.context.queueTask(on: .networking, document: nil, steps: logStep("task"))
    #expect(host.runReadyWork() == nil)
    #expect(host.loop.engine.log == ["task"])
  }

  @Test func runsABatchAndAsksToRunAgainAtOnce() {
    let host = MainActorHost(engine: FakeEngine(), frameInterval: nil)
    host.taskBatchSize = 2
    for number in 1...3 {
      host.loop.context.queueTask(on: .networking, document: nil, steps: logStep("\(number)"))
    }
    let again = host.runReadyWork()
    #expect(host.loop.engine.log == ["1", "2"])
    #expect(again != nil)
    #expect(host.runReadyWork() == nil)
    #expect(host.loop.engine.log == ["1", "2", "3"])
  }

  @Test func waitsForTheNextTimer() {
    let host = MainActorHost(engine: FakeEngine(), frameInterval: nil)
    let document = host.loop.context.addDocument()
    _ = host.loop.context.setTimeout(logging("later"), timeout: 3_600_000, document: document)
    let wake = host.runReadyWork()
    #expect(wake == host.loop.nextTimerDeadline)
    #expect(wake != nil)
    #expect(host.loop.engine.log.isEmpty)
  }

  @Test func sleepsAtLeastAsLongAsToldWhenOnlyTimersWait() {
    let host = MainActorHost(engine: FakeEngine(), frameInterval: nil)
    let document = host.loop.context.addDocument()
    _ = host.loop.context.setTimeout(logging("soon"), timeout: 60_000, document: document)
    host.leastSleep = .seconds(3600)
    #expect((host.runReadyWork() ?? .zero) >= .seconds(3600))
    host.leastSleep = nil
    #expect(host.runReadyWork() == host.loop.nextTimerDeadline)
  }

  @Test func aTimerDueAgainAfterAFullBatchWaitsForTheLeastSleep() {
    let host = MainActorHost(engine: FakeEngine(), frameInterval: nil)
    host.taskBatchSize = 1
    host.leastSleep = .seconds(3600)
    let document = host.loop.context.addDocument()
    _ = host.loop.context.setInterval(logging("tick"), timeout: 0, document: document)
    #expect((host.runReadyWork() ?? .zero) >= .seconds(3600))
  }

  @Test func timersDueTogetherAllFireBeforeTheLeastSleep() {
    let host = MainActorHost(engine: FakeEngine(), frameInterval: nil)
    host.taskBatchSize = 1
    host.leastSleep = .seconds(3600)
    let document = host.loop.context.addDocument()
    _ = host.loop.context.setTimeout(logging("first"), timeout: 0, document: document)
    _ = host.loop.context.setTimeout(logging("second"), timeout: 0, document: document)
    #expect((host.runReadyWork() ?? .seconds(3600)) < .seconds(3600))
    #expect(host.runReadyWork() == nil)
    #expect(host.loop.engine.log == ["first", "second"])
  }

  @Test func aLeastSleepWaitsForNothingWhenThereIsNoTimer() {
    let host = MainActorHost(engine: FakeEngine(), frameInterval: nil)
    host.leastSleep = .seconds(1)
    #expect(host.runReadyWork() == nil)
  }

  @Test func providesFramesOnlyWhileSomethingWantsOne() {
    let host = MainActorHost(engine: FakeEngine(), frameInterval: .seconds(3600))
    let document = host.loop.context.addDocument()
    #expect(host.runReadyWork() == nil)
    _ = host.loop.context.requestAnimationFrame(logging("frame"), document: document)
    #expect(host.runReadyWork() == .seconds(3600))
  }

  @Test func theAppsDisplayLinkProvidesRenderingOpportunities() {
    let host = MainActorHost(engine: FakeEngine(), frameInterval: nil)
    let document = host.loop.context.addDocument()
    _ = host.loop.context.requestAnimationFrame(logging("frame"), document: document)
    host.renderingOpportunity()
    _ = host.runReadyWork()
    #expect(host.loop.engine.log == ["frame"])
  }
}
