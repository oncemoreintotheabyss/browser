extension WindowEventLoop where Engine: ~Copyable {
  /// A rendering opportunity, which the host's display link provides: steps
  /// 2 and 3 of what a window event loop runs in parallel
  /// (https://html.spec.whatwg.org/multipage/webappapis.html#event-loop-processing-model).
  /// It sets the last render opportunity time and queues a task on the
  /// rendering task source to update the rendering.
  ///
  /// `documents` are those whose navigables have the opportunity; nil means
  /// all of them. Only one such task is queued at a time: while one waits, a
  /// new opportunity only moves its time on.
  public mutating func renderingOpportunity(for documents: Set<DocumentID>? = nil) {
    context.lastRenderOpportunityTime = context.now
    context.documentsWithRenderingOpportunity = documents
    guard !context.isRenderingUpdateQueued else { return }
    context.isRenderingUpdateQueued = true
    context.queueTask(on: .rendering, document: nil) { loop in
      loop.context.isRenderingUpdateQueued = false
      loop.updateTheRendering()
    }
  }

  /// The steps of the task a rendering opportunity queues: "update the
  /// rendering".
  mutating func updateTheRendering() {
    let steps = renderingSteps
    // Step 1.
    let frameTimestamp = context.lastRenderOpportunityTime
    // Steps 2 to 5.
    let documents = documentsToUpdate(steps)
    runStepsBeforeAnimationFrames(steps, documents: documents, frameTimestamp: frameTimestamp)
    // Step 14.
    for document in documents {
      runAnimationFrameCallbacks(
        document: document,
        now: relativeTime(frameTimestamp, document: document)
      )
    }
    runStepsAfterAnimationFrames(steps, documents: documents)
  }

  /// Steps 6 to 13, each for every document before the next.
  private mutating func runStepsBeforeAnimationFrames(
    _ steps: RenderingSteps<Engine>,
    documents: [DocumentID],
    frameTimestamp: Duration
  ) {
    for document in documents { steps.reveal(document, &self) }
    for document in documents { steps.flushAutofocusCandidates(document, &self) }
    for document in documents { steps.runResizeSteps(document, &self) }
    for document in documents { steps.runScrollSteps(document, &self) }
    for document in documents { steps.evaluateMediaQueries(document, &self) }
    for document in documents {
      steps.updateAnimations(document, relativeTime(frameTimestamp, document: document), &self)
    }
    for document in documents { steps.runFullscreenSteps(document, &self) }
    for document in documents { steps.runContextLostSteps(document, &self) }
  }

  /// Steps 15 to 23, each for every document before the next. Step 15's
  /// start time only feeds step 20, which is the paint timing hook's.
  private mutating func runStepsAfterAnimationFrames(
    _ steps: RenderingSteps<Engine>,
    documents: [DocumentID]
  ) {
    for document in documents { updateStyleAndLayout(document: document, steps: steps) }
    for document in documents { steps.fixUpFocus(document, &self) }
    for document in documents { steps.performPendingTransitionOperations(document, &self) }
    for document in documents {
      steps.updateIntersectionObservations(
        document,
        relativeTime(context.now, document: document),
        &self
      )
    }
    for document in documents { steps.recordPaintTiming(document, &self) }
    for document in documents { steps.updateTheRenderingOrUserInterface(document, &self) }
    for document in documents { steps.processTopLayerRemovals(document, &self) }
  }

  /// Steps 2 to 5: the fully active documents in the loop's order, less the
  /// ones that cannot be rendered, need no rendering, or are skipped.
  private func documentsToUpdate(_ steps: RenderingSteps<Engine>) -> [DocumentID] {
    let opportunity = context.documentsWithRenderingOpportunity
    return context.documentsInOrder.filter { document in
      guard context.isFullyActive(document) else { return false }
      // Step 3.
      guard steps.isRenderable(document), opportunity?.contains(document) ?? true else {
        return false
      }
      // Step 4.
      guard steps.wouldHaveVisibleEffect(document) || context.hasAnimationFrameCallbacks(document)
      else { return false }
      // Step 5.
      return !steps.prefersToSkip(document)
    }
  }

  /// Step 16 for one document: style and layout until content-visibility and
  /// resize observers settle.
  private mutating func updateStyleAndLayout(document: DocumentID, steps: RenderingSteps<Engine>) {
    var resizeObserverDepth = 0
    while true {
      steps.updateStyleAndLayout(document, &self)
      if steps.determineProximityToTheViewport(document, &self) {
        continue
      }
      guard let depth = steps.broadcastResizeObservations(document, resizeObserverDepth, &self)
      else { break }
      resizeObserverDepth = depth
    }
    steps.deliverResizeLoopError(document, &self)
  }

  /// Run the animation frame callbacks
  /// (https://html.spec.whatwg.org/multipage/imagebitmap-and-animations.html#run-the-animation-frame-callbacks).
  /// Callbacks requested while they run wait for the next frame.
  mutating func runAnimationFrameCallbacks(document: DocumentID, now: DOMHighResTimeStamp) {
    let handles = context.documents[document]?.animationFrameCallbacks.entries.map(\.handle) ?? []
    for handle in handles {
      guard let callback = context.documents[document]?.animationFrameCallbacks.remove(handle)
      else { continue }
      invoke(callback, arguments: .timestamp(now))
      engine.release(callback)
    }
  }

  /// The relative high resolution time given `time` and the document's
  /// window (https://w3c.github.io/hr-time/#dfn-relative-high-resolution-time),
  /// without coarsening.
  func relativeTime(_ time: Duration, document: DocumentID) -> DOMHighResTimeStamp {
    let sinceOrigin = time - (context.timeOrigin(of: document) ?? .zero)
    let (seconds, attoseconds) = sinceOrigin.components
    return Double(seconds) * 1000 + Double(attoseconds) / 1e15
  }
}
