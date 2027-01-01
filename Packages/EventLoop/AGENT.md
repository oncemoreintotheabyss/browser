# EventLoop

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The HTML standard's window event loop ([Event loops](https://html.spec.whatwg.org/multipage/webappapis.html#event-loops)): task queues per task source and the choice between them, the processing model, the microtask queue and "perform a microtask checkpoint", "clean up after running script", timers, animation frame callbacks, "update the rendering" at rendering opportunities, and "spin the event loop" and "pause" as far as a loop without a thread of its own can have them.

Not here: running script (a script engine plugs in through `ScriptEngine`), and everything "update the rendering" calls into (style, layout, paint, resize and intersection observers, animations, fullscreen): those are hooks the host supplies.
No worker or worklet event loops yet, no `requestIdleCallback` idle periods, no long task reporting.

## Contract

Exposed to the browser engine (the document glue, bindings) and to script engines:

- `WindowEventLoop<Engine>`: a noncopyable struct owning the engine (`engine`) and everything else (`context`).
  `runNextTask()` is one run through the processing model; `invoke(_:arguments:)` invokes a callback the way Web IDL does with "report", followed by a microtask checkpoint when no script is running; `performMicrotaskCheckpoint()`.
- `EventLoopContext<Engine>`: the loop without its engine, which the engine gets `inout` while it runs script.
  Documents (`addDocument`, `setFullyActive`, `isFullyActive`, `timeOrigin(of:)`), `queueTask(on:document:steps:)`, `queueMicrotask(_:)`, `hasRunnableTask`.
- `ScriptEngine`: the seam a script engine implements.
  `invoke(_:arguments:context:)` calls a callback, `run(_:context:)` runs a job the engine queued as a microtask, `report(_:context:)` reports an exception, `release(_:)` drops a callback the loop no longer needs, and `finishMicrotaskCheckpoint(context:)` (optional) does the end of a checkpoint that belongs to the engine.
- Timers on the context: `setTimeout(_:timeout:document:)` and `setInterval(_:timeout:document:)` (the timer initialization steps, taking the Web IDL `long` the bindings converted), `clearTimer(_:document:)` (both `clearTimeout` and `clearInterval`; it hands the handler back for the engine to release), `runStepsAfterTimeout(document:milliseconds:completionSteps:)` for other specifications, and `nextTimerDeadline`.
- Animation frames on the context: `requestAnimationFrame(_:document:)`, `cancelAnimationFrame(_:document:)` (hands the callback back), `hasAnimationFrameCallbacks`.
- Rendering on the loop: `renderingOpportunity(for:)`, which a host's display link calls, and `renderingSteps`, a `RenderingSteps<Engine>` of hooks, one per step of "update the rendering" that is not the loop's own (filters for steps 3 to 5, then reveal, autofocus, resize, scroll, media queries, animations, fullscreen, context lost, style and layout with the content-visibility and resize observer loop, focus fix-up, view transitions, intersection observers, paint timing, paint, top layer removals).
  `discard(_:)` forgets a destroyed document.
- `spin(until:then:)` and `pause(until:then:)` on the loop, with the steps after the spin or pause as a continuation; `context.isPaused`.
- `DeterministicHost<Engine>`: drives a loop on a `ManualClock`, with an optional fake display (`frameInterval`).
  `runUntilIdle()`, `renderFrame()`, and `advance(by:)`, which stops at every timer deadline and frame on the way.
- `MainActorHost<Engine>`: drives a loop on the main actor for the app.
  `start()`, `stop()`, `wake()` (after queuing work from outside the loop's tasks), `requestRendering()`, `renderingOpportunity()` (for the app's display link), and `runReadyWork()`, one round of what it does between sleeps.
  `leastSleep` makes its timers fire together and less often, for a page that is not showing.
- `TaskSource`, `DocumentID`, `Microtask` (`.callback`, `.job`, `.steps`), `TaskSteps`, `CallbackArguments`, `DOMHighResTimeStamp`.
- `EventLoopClock`, with `ManualClock` for tests and `ContinuousEventLoopClock` for the app.

Consumed: nothing.
The engine plugs in through `ScriptEngine`.

## Conformance

The web-platform-tests for the event loop (`html/webappapis/scripting/event-loops/`) and timers (`html/webappapis/timers/`) are script-driven and need a browser with a DOM.
Their ordering expectations are ported by hand as deterministic tests against the fake engine in `Tests/EventLoopTests/FakeEngine.swift`; each test cites the upstream file and commit.
There is no ratchet: a ported case either holds or the build fails.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
