import Testing

@testable import EventLoop

/// Rendering steps that log each step's name and document number.
func loggingRenderingSteps() -> RenderingSteps<FakeEngine> {
  func step(_ name: String) -> RenderingStep<FakeEngine> {
    { document, loop in loop.engine.log.append("\(name) \(document.number)") }
  }
  func timedStep(_ name: String) -> TimedRenderingStep<FakeEngine> {
    { document, _, loop in loop.engine.log.append("\(name) \(document.number)") }
  }
  var steps = RenderingSteps<FakeEngine>()
  steps.reveal = step("reveal")
  steps.flushAutofocusCandidates = step("autofocus")
  steps.runResizeSteps = step("resize")
  steps.runScrollSteps = step("scroll")
  steps.evaluateMediaQueries = step("media queries")
  steps.updateAnimations = timedStep("animations")
  steps.runFullscreenSteps = step("fullscreen")
  steps.runContextLostSteps = step("context lost")
  steps.updateStyleAndLayout = step("style and layout")
  steps.deliverResizeLoopError = step("resize loop error")
  steps.fixUpFocus = step("focus")
  steps.performPendingTransitionOperations = step("transitions")
  steps.updateIntersectionObservations = timedStep("intersection observers")
  steps.recordPaintTiming = step("paint timing")
  steps.updateTheRenderingOrUserInterface = step("paint")
  steps.processTopLayerRemovals = step("top layer")
  return steps
}

@Suite struct RenderingTests {
  @Test func updatesTheRenderingInTheStandardsOrder() {
    var host = DeterministicHost(engine: FakeEngine(), renderingSteps: loggingRenderingSteps())
    let document = host.loop.context.addDocument()
    _ = host.loop.context.requestAnimationFrame(logging("animation frame"), document: document)
    host.renderFrame()
    #expect(
      host.loop.engine.log == [
        "reveal 0", "autofocus 0", "resize 0", "scroll 0", "media queries 0", "animations 0",
        "fullscreen 0", "context lost 0", "animation frame", "style and layout 0",
        "resize loop error 0", "focus 0", "transitions 0", "intersection observers 0",
        "paint timing 0", "paint 0", "top layer 0",
      ])
  }

  @Test func runsEachStepForEveryDocumentBeforeTheNextStep() {
    var steps = RenderingSteps<FakeEngine>()
    steps.runResizeSteps = { document, loop in loop.engine.log.append("resize \(document.number)") }
    steps.runScrollSteps = { document, loop in loop.engine.log.append("scroll \(document.number)") }
    var host = DeterministicHost(engine: FakeEngine(), renderingSteps: steps)
    _ = host.loop.context.addDocument()
    _ = host.loop.context.addDocument()
    host.renderFrame()
    #expect(host.loop.engine.log == ["resize 0", "resize 1", "scroll 0", "scroll 1"])
  }

  @Test func skipsDocumentsThatCannotOrNeedNotBeRendered() {
    var steps = RenderingSteps<FakeEngine>()
    steps.isRenderable = { $0.number != 1 }
    steps.wouldHaveVisibleEffect = { $0.number != 2 && $0.number != 3 }
    steps.prefersToSkip = { $0.number == 4 }
    steps.updateTheRenderingOrUserInterface = { document, loop in
      loop.engine.log.append("paint \(document.number)")
    }
    var host = DeterministicHost(engine: FakeEngine(), renderingSteps: steps)
    let documents = (0..<6).map { _ in host.loop.context.addDocument() }
    host.loop.context.setFullyActive(false, document: documents[5])
    // No visible effect, but animation frame callbacks to run.
    _ = host.loop.context.requestAnimationFrame(logging("frame 3"), document: documents[3])
    host.renderFrame()
    #expect(host.loop.engine.log == ["frame 3", "paint 0", "paint 3"])
  }

  @Test func updatesOnlyTheDocumentsWithTheRenderingOpportunity() {
    var steps = RenderingSteps<FakeEngine>()
    steps.updateTheRenderingOrUserInterface = { document, loop in
      loop.engine.log.append("paint \(document.number)")
    }
    var host = DeterministicHost(engine: FakeEngine(), renderingSteps: steps)
    _ = host.loop.context.addDocument()
    let second = host.loop.context.addDocument()
    host.loop.renderingOpportunity(for: [second])
    host.runUntilIdle()
    #expect(host.loop.engine.log == ["paint 1"])
  }

  @Test func queuesOneUpdateForOpportunitiesThatComeBeforeItRuns() {
    var steps = RenderingSteps<FakeEngine>()
    steps.updateAnimations = { _, timestamp, loop in loop.engine.log.append("frame at \(timestamp)")
    }
    let clock = ManualClock()
    var host = DeterministicHost(engine: FakeEngine(), clock: clock, renderingSteps: steps)
    _ = host.loop.context.addDocument()
    host.loop.renderingOpportunity()
    clock.advance(by: .milliseconds(16))
    host.loop.renderingOpportunity()
    host.runUntilIdle()
    #expect(host.loop.engine.log == ["frame at 16.0"])
  }

  @Test func runsStyleAndLayoutAgainUntilResizeObservationsSettle() {
    var steps = RenderingSteps<FakeEngine>()
    steps.updateStyleAndLayout = { _, loop in loop.engine.log.append("layout") }
    steps.broadcastResizeObservations = { _, depth, loop in
      loop.engine.log.append("observe at \(depth)")
      return depth < 2 ? depth + 1 : nil
    }
    var host = DeterministicHost(engine: FakeEngine(), renderingSteps: steps)
    _ = host.loop.context.addDocument()
    host.renderFrame()
    #expect(
      host.loop.engine.log == [
        "layout", "observe at 0", "layout", "observe at 1", "layout", "observe at 2",
      ])
  }

  @Test func theFakeDisplayProvidesAnOpportunityEachFrameInterval() {
    var host = DeterministicHost(engine: FakeEngine(), frameInterval: .milliseconds(16))
    let document = host.loop.context.addDocument()
    _ = host.loop.context.requestAnimationFrame(
      Self.frameLoop(document: document), document: document)
    host.advance(by: .milliseconds(50))
    #expect(host.loop.engine.log == ["frame at 16.0", "frame at 32.0", "frame at 48.0"])
  }

  /// An animation frame callback that logs its timestamp and requests the
  /// next frame.
  static func frameLoop(document: DocumentID) -> FakeCallback {
    callback("frame") { engine, context, arguments throws(FakeException) in
      guard case .timestamp(let time) = arguments else { return }
      engine.log.append("frame at \(time)")
      _ = context.requestAnimationFrame(frameLoop(document: document), document: document)
    }
  }
}
