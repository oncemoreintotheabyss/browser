/// A step of "update the rendering" for one document, with the whole loop at
/// hand so it can fire events and invoke callbacks.
public typealias RenderingStep<Engine: ScriptEngine & ~Copyable> =
  (DocumentID, inout WindowEventLoop<Engine>) -> Void

/// A step of "update the rendering" that takes a timestamp: the relative high
/// resolution time for the document, in milliseconds.
public typealias TimedRenderingStep<Engine: ScriptEngine & ~Copyable> =
  (DocumentID, DOMHighResTimeStamp, inout WindowEventLoop<Engine>) -> Void

/// What "update the rendering" asks of the rest of the browser
/// (https://html.spec.whatwg.org/multipage/webappapis.html#update-the-rendering).
///
/// The loop decides which documents to update and runs the steps in the
/// standard's order, including the animation frame callbacks, which it owns.
/// Everything else is a hook: by default a filter keeps every document and a
/// step does nothing. Each property is named for the step it stands for.
public struct RenderingSteps<Engine: ScriptEngine & ~Copyable> {
  /// Step 3, "filter non-renderable documents": false if the document is
  /// render-blocked, hidden, or has its rendering suppressed for view
  /// transitions.
  public var isRenderable: (DocumentID) -> Bool = { _ in true }

  /// Step 4, "unnecessary rendering": false if the user agent believes
  /// updating the rendering would have no visible effect. A document with
  /// animation frame callbacks is updated anyway.
  public var wouldHaveVisibleEffect: (DocumentID) -> Bool = { _ in true }

  /// Step 5: true to skip the document for other reasons.
  public var prefersToSkip: (DocumentID) -> Bool = { _ in false }

  /// Step 6: reveal the document.
  public var reveal: RenderingStep<Engine> = { _, _ in }

  /// Step 7: flush autofocus candidates (for top-level traversables only;
  /// the hook decides).
  public var flushAutofocusCandidates: RenderingStep<Engine> = { _, _ in }

  /// Step 8: the resize steps (CSSOM View).
  public var runResizeSteps: RenderingStep<Engine> = { _, _ in }

  /// Step 9: the scroll steps (CSSOM View).
  public var runScrollSteps: RenderingStep<Engine> = { _, _ in }

  /// Step 10: evaluate media queries and report changes (CSSOM View).
  public var evaluateMediaQueries: RenderingStep<Engine> = { _, _ in }

  /// Step 11: update animations and send events (Web Animations), with the
  /// frame's timestamp.
  public var updateAnimations: TimedRenderingStep<Engine> = { _, _, _ in }

  /// Step 12: the fullscreen steps (Fullscreen API).
  public var runFullscreenSteps: RenderingStep<Engine> = { _, _ in }

  /// Step 13: the context lost steps of canvases whose backing storage was
  /// lost.
  public var runContextLostSteps: RenderingStep<Engine> = { _, _ in }

  /// Step 16.2.1: recalculate styles and update layout.
  public var updateStyleAndLayout: RenderingStep<Engine> = { _, _ in }

  /// Steps 16.2.2 to 16.2.3: determine proximity to the viewport of elements
  /// with `content-visibility: auto`. Returns true if an element's initial
  /// determination made it relevant to the user, so style and layout run
  /// again.
  public var determineProximityToTheViewport: (DocumentID, inout WindowEventLoop<Engine>) -> Bool =
    { _, _ in false }

  /// Steps 16.2.5 and 16.2.6: gather active resize observations at the
  /// given depth and, if there are any, broadcast them. Returns the new
  /// depth, or nil if there were none.
  public var broadcastResizeObservations: (DocumentID, Int, inout WindowEventLoop<Engine>) -> Int? =
    { _, _, _ in nil }

  /// Step 16.3: deliver the resize loop error if observations were skipped.
  public var deliverResizeLoopError: RenderingStep<Engine> = { _, _ in }

  /// Step 17: run the focusing steps for the viewport if the focused area is
  /// no longer focusable.
  public var fixUpFocus: RenderingStep<Engine> = { _, _ in }

  /// Step 18: perform pending transition operations (CSS View Transitions).
  public var performPendingTransitionOperations: RenderingStep<Engine> = { _, _ in }

  /// Step 19: update intersection observations (Intersection Observer), with
  /// the current time.
  public var updateIntersectionObservations: TimedRenderingStep<Engine> = { _, _, _ in }

  /// Steps 20 and 21: record rendering time and mark paint timing.
  public var recordPaintTiming: RenderingStep<Engine> = { _, _ in }

  /// Step 22: update the rendering or user interface of the document to
  /// reflect the current state: paint.
  public var updateTheRenderingOrUserInterface: RenderingStep<Engine> = { _, _ in }

  /// Step 23: process top layer removals.
  public var processTopLayerRemovals: RenderingStep<Engine> = { _, _ in }

  public init() {}
}
