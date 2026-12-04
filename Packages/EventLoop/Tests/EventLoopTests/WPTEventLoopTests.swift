import Testing

@testable import EventLoop

/// Ordering cases from web-platform-tests
/// `html/webappapis/scripting/event-loops/`, at commit
/// 3847dd981ae8d7de10c9750d25821f280e7ef2a0, with Swift closures standing in
/// for the JavaScript and the fake engine's promises for real ones.
@Suite struct WPTEventLoopTests {
  /// `Promise.resolve().then(...)`, logging `entry`.
  static func logInPromise(
    _ entry: String,
    _ engine: inout FakeEngine,
    _ context: inout EventLoopContext<FakeEngine>
  ) {
    let resolved = engine.resolvedPromise()
    _ = engine.then(resolved, context: &context) { engine, _ throws(FakeException) in
      engine.log.append(entry)
      return .undefined
    }
  }

  /// `outer.setAttribute(...)` with a mutation observer on `outer` that logs
  /// "mutate": the DOM's "queue a mutation observer microtask".
  static func setAttribute(
    _ engine: inout FakeEngine, _ context: inout EventLoopContext<FakeEngine>
  ) {
    guard !engine.mutationObserverMicrotaskQueued else { return }
    engine.mutationObserverMicrotaskQueued = true
    context.queueMicrotask(
      .steps { loop in
        loop.engine.mutationObserverMicrotaskQueued = false
        loop.invoke(logging("mutate"))
      })
  }

  /// The click listener of the "Level 1 bossfight" cases.
  static func onClick(document: DocumentID) -> FakeCallback {
    callback("onClick") { engine, context, _ throws(FakeException) in
      engine.log.append("click")
      _ = context.setTimeout(logging("timeout"), timeout: 0, document: document)
      logInPromise("promise", &engine, &context)
      setAttribute(&engine, &context)
    }
  }

  /// task_microtask_ordering.html, "Basic task and microtask ordering".
  @Test func basicTaskAndMicrotaskOrdering() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let body: FakeScript = { engine, context, _ throws(FakeException) in
      engine.log.append("script start")
      _ = context.setTimeout(logging("setTimeout"), timeout: 0, document: document)
      let resolved = engine.resolvedPromise()
      let first = engine.then(resolved, context: &context) { engine, _ throws(FakeException) in
        engine.log.append("promise1")
        return .undefined
      }
      _ = engine.then(first, context: &context) { engine, _ throws(FakeException) in
        engine.log.append("promise2")
        return .undefined
      }
      engine.log.append("script end")
    }
    host.loop.context.queueTask(on: .domManipulation, document: document, steps: script(body))
    host.runUntilIdle()
    #expect(
      host.loop.engine.log == ["script start", "script end", "promise1", "promise2", "setTimeout"])
  }

  /// task_microtask_ordering.html, "Level 1 bossfight (synthetic click)":
  /// `inner.click()` dispatches synchronously, so both listeners run inside
  /// one script and no microtask runs between them.
  @Test func levelOneBossfightWithASyntheticClick() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let listener = Self.onClick(document: document)
    let body: FakeScript = { engine, context, arguments throws(FakeException) in
      try listener.body(&engine, &context, arguments)
      try listener.body(&engine, &context, arguments)
    }
    host.loop.context.queueTask(on: .domManipulation, document: document, steps: script(body))
    host.runUntilIdle()
    #expect(
      host.loop.engine.log == [
        "click", "click", "promise", "mutate", "promise", "timeout", "timeout",
      ])
  }

  /// task_microtask_ordering-manual.html, "Level 1 bossfight (manual
  /// click)": a user's click is a task that invokes each listener as a
  /// callback, so a microtask checkpoint follows each one.
  @Test func levelOneBossfightWithAUserClick() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let listener = Self.onClick(document: document)
    host.loop.context.queueTask(on: .userInteraction, document: document) { loop in
      loop.invoke(listener)
      loop.invoke(listener)
    }
    host.runUntilIdle()
    #expect(
      host.loop.engine.log == [
        "click", "promise", "mutate", "click", "promise", "mutate", "timeout", "timeout",
      ])
  }

  /// microtask_after_script.html: microtasks run as soon as the script
  /// ends, before a timer due at once, and a promise resolved with a promise
  /// takes two more jobs to settle.
  @Test func microtasksRunRightAfterTheScript() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    host.loop.context.queueTask(
      on: .domManipulation, document: document,
      steps: script(Self.promiseChainScript(document: document)))
    host.runUntilIdle()
    #expect(host.loop.engine.log == ["promise 1", "promise 2", "promise 1 child", "timeout"])
  }

  /// microtask_after_raf.html: the same, from an animation frame callback.
  @Test func microtasksRunRightAfterAnAnimationFrameCallback() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let frame = callback("frame", Self.promiseChainScript(document: document))
    _ = host.loop.context.requestAnimationFrame(frame, document: document)
    host.renderFrame()
    #expect(host.loop.engine.log == ["promise 1", "promise 2", "promise 1 child", "timeout"])
  }

  /// worker_microtask_after_raf.html, for a window instead of a worker: a
  /// microtask the first of two animation frame callbacks in one frame queues
  /// runs before the second.
  @Test func aMicrotaskRunsBetweenAnimationFrameCallbacks() {
    var host = makeHost()
    let document = host.loop.context.addDocument()
    let first = callback("first") { engine, context, _ throws(FakeException) in
      Self.logInPromise("microtask of first", &engine, &context)
    }
    _ = host.loop.context.requestAnimationFrame(first, document: document)
    _ = host.loop.context.requestAnimationFrame(logging("second"), document: document)
    host.renderFrame()
    #expect(host.loop.engine.log == ["microtask of first", "second"])
  }

  /// raf-from-animation-event-serviced-in-same-rendering-update.html: an
  /// animation finishing in "update animations and send events" requests an
  /// animation frame and sets a timeout; the frame callback runs in the same
  /// update, before the timeout.
  @Test func anAnimationFrameRequestedByAnAnimationEventRunsInTheSameUpdate() {
    var steps = RenderingSteps<FakeEngine>()
    let finished = callback("finished") { engine, context, _ throws(FakeException) in
      engine.log.append("finish")
      let document = context.documentsInOrder[0]
      _ = context.setTimeout(logging("timeout"), timeout: 0, document: document)
      _ = context.requestAnimationFrame(logging("raf"), document: document)
    }
    steps.updateAnimations = { _, _, loop in loop.invoke(finished) }
    var host = DeterministicHost(engine: FakeEngine(), renderingSteps: steps)
    _ = host.loop.context.addDocument()
    host.renderFrame()
    #expect(host.loop.engine.log == ["finish", "raf", "timeout"])
  }

  /// The script of microtask_after_script.html and microtask_after_raf.html.
  static func promiseChainScript(document: DocumentID) -> FakeScript {
    { engine, context, _ throws(FakeException) in
      let resolved = engine.resolvedPromise()
      let first = engine.then(resolved, context: &context) { engine, _ throws(FakeException) in
        engine.log.append("promise 1")
        return .promise(engine.resolvedPromise())
      }
      _ = engine.then(first, context: &context) { engine, _ throws(FakeException) in
        engine.log.append("promise 1 child")
        return .undefined
      }
      logInPromise("promise 2", &engine, &context)
      _ = context.setTimeout(logging("timeout"), timeout: 0, document: document)
    }
  }
}
