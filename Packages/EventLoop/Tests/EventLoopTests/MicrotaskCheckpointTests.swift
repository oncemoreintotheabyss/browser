import Testing

@testable import EventLoop

@Suite struct MicrotaskCheckpointTests {
  @Test func performsACheckpointAfterEachTask() {
    var loop = makeLoop()
    loop.context.queueTask(on: .networking, document: nil) { loop in
      loop.engine.log.append("task 1")
      loop.context.queueMicrotask(.steps(logStep("microtask 1")))
    }
    loop.context.queueTask(on: .networking, document: nil, steps: logStep("task 2"))
    while loop.runNextTask() {}
    #expect(loop.engine.log == ["task 1", "microtask 1", "task 2"])
  }

  @Test func drainsMicrotasksQueuedByMicrotasks() {
    var loop = makeLoop()
    loop.context.queueTask(on: .networking, document: nil) { loop in
      loop.context.queueMicrotask(
        .steps { loop in
          loop.engine.log.append("a")
          loop.context.queueMicrotask(.steps(logStep("c")))
        })
      loop.context.queueMicrotask(.steps(logStep("b")))
    }
    loop.context.queueTask(on: .networking, document: nil, steps: logStep("next task"))
    while loop.runNextTask() {}
    #expect(loop.engine.log == ["a", "b", "c", "next task"])
  }

  @Test func performsACheckpointAfterEachCallbackATaskInvokes() {
    var loop = makeLoop()
    let first = callback("first") { engine, context, _ throws(FakeException) in
      engine.log.append("first")
      context.queueMicrotask(.steps(logStep("microtask of first")))
    }
    loop.context.queueTask(on: .userInteraction, document: nil) { loop in
      loop.invoke(first)
      loop.invoke(logging("second"))
    }
    while loop.runNextTask() {}
    #expect(loop.engine.log == ["first", "microtask of first", "second"])
  }

  @Test func aCallbackInvokedByAMicrotaskDoesNotStartANestedCheckpoint() {
    var loop = makeLoop()
    let inner = callback("inner") { engine, context, _ throws(FakeException) in
      engine.log.append("inner")
      context.queueMicrotask(.steps(logStep("queued by inner")))
    }
    loop.context.queueTask(on: .networking, document: nil) { loop in
      loop.context.queueMicrotask(
        .steps { loop in
          loop.invoke(inner)
          loop.engine.log.append("after inner")
        })
      loop.context.queueMicrotask(.steps(logStep("second microtask")))
    }
    while loop.runNextTask() {}
    #expect(
      loop.engine.log == ["inner", "after inner", "second microtask", "queued by inner"])
  }

  @Test func queueMicrotaskInvokesTheCallbackAndReleasesIt() {
    var loop = makeLoop()
    loop.context.queueMicrotask(.callback(logging("callback")))
    loop.performMicrotaskCheckpoint()
    #expect(loop.engine.log == ["callback"])
    #expect(loop.engine.released == ["callback"])
  }

  @Test func reportsAnExceptionAfterTheCheckpointThatFollowsTheCallback() {
    var loop = makeLoop()
    let throwing = callback("throwing") { _, context, _ throws(FakeException) in
      context.queueMicrotask(.steps(logStep("microtask")))
      throw FakeException(message: "boom")
    }
    loop.context.queueTask(on: .networking, document: nil) { loop in
      loop.invoke(throwing)
      loop.engine.log.append("task goes on")
    }
    while loop.runNextTask() {}
    #expect(loop.engine.log == ["microtask", "report boom", "task goes on"])
  }

  @Test func reportsWhatAPromiseJobThrowsAndGoesOn() {
    var loop = makeLoop()
    let script = callback("script") { engine, context, _ throws(FakeException) in
      let resolved = engine.resolvedPromise()
      _ = engine.then(resolved, context: &context) { _, _ throws(FakeException) in
        throw FakeException(message: "rejected")
      }
      _ = engine.then(resolved, context: &context) { engine, _ throws(FakeException) in
        engine.log.append("second reaction")
        return .undefined
      }
    }
    loop.invoke(script)
    #expect(loop.engine.log == ["report rejected", "second reaction"])
  }

  @Test func letsTheEngineFinishEachCheckpoint() {
    var loop = makeLoop()
    loop.context.queueTask(on: .networking, document: nil, steps: logStep("task"))
    loop.runNextTask()
    #expect(loop.engine.checkpointsFinished == 1)
    #expect(!loop.context.isPerformingMicrotaskCheckpoint)
  }
}
