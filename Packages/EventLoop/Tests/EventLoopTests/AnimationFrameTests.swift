import Testing

@testable import EventLoop

@Suite struct AnimationFrameTests {
  @Test func callbacksGetTheFrameTimeRelativeToTheirWindowsTimeOrigin() {
    let clock = ManualClock()
    var host = DeterministicHost(engine: FakeEngine(), clock: clock)
    clock.advance(by: .milliseconds(100))
    let document = host.loop.context.addDocument()
    clock.advance(by: .microseconds(16_500))
    _ = host.loop.context.requestAnimationFrame(
      RenderingTests.frameLoop(document: document), document: document)
    host.renderFrame()
    #expect(host.loop.engine.log == ["frame at 16.5"])
  }

  @Test func handlesCountUpFromOne() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let first = host.loop.context.requestAnimationFrame(logging("a"), document: document)
    let second = host.loop.context.requestAnimationFrame(logging("b"), document: document)
    #expect([first, second] == [1, 2])
  }

  @Test func aCancelledCallbackDoesNotRunAndComesBack() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let handle = host.loop.context.requestAnimationFrame(logging("cancelled"), document: document)
    _ = host.loop.context.requestAnimationFrame(logging("kept"), document: document)
    let cancelled = host.loop.context.cancelAnimationFrame(handle, document: document)
    #expect(cancelled?.name == "cancelled")
    host.renderFrame()
    #expect(host.loop.engine.log == ["kept"])
    #expect(host.loop.engine.released == ["kept"])
  }

  @Test func aCallbackCancelledByAnEarlierOneInTheSameFrameDoesNotRun() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let canceller = callback("canceller") { engine, context, _ throws(FakeException) in
      engine.log.append("canceller")
      if let cancelled = context.cancelAnimationFrame(2, document: document) {
        engine.release(cancelled)
      }
    }
    _ = host.loop.context.requestAnimationFrame(canceller, document: document)
    _ = host.loop.context.requestAnimationFrame(logging("cancelled"), document: document)
    host.renderFrame()
    #expect(host.loop.engine.log == ["canceller"])
  }

  @Test func aCallbackRequestedDuringTheCallbacksWaitsForTheNextFrame() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    _ = host.loop.context.requestAnimationFrame(
      RenderingTests.frameLoop(document: document), document: document)
    host.renderFrame()
    #expect(host.loop.engine.log.count == 1)
    #expect(host.loop.context.hasAnimationFrameCallbacks)
    host.renderFrame()
    #expect(host.loop.engine.log.count == 2)
  }

  @Test func discardingADocumentReleasesItsCallbacksAndDropsItsTasks() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    _ = host.loop.context.requestAnimationFrame(logging("frame"), document: document)
    _ = host.loop.context.setTimeout(logging("timer"), timeout: 10, document: document)
    host.loop.context.queueTask(on: .networking, document: document, steps: logStep("task"))
    host.loop.discard(document)
    host.advance(by: .milliseconds(20))
    host.renderFrame()
    #expect(host.loop.engine.log.isEmpty)
    #expect(host.loop.engine.released.sorted() == ["frame", "timer"])
    #expect(host.loop.context.documentsInOrder.isEmpty)
  }
}
