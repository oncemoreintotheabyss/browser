# EventLoop

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The HTML standard's window event loop ([Event loops](https://html.spec.whatwg.org/multipage/webappapis.html#event-loops)): task queues per task source and the choice between them, the processing model, the microtask queue and "perform a microtask checkpoint", "clean up after running script", timers, animation frame callbacks, "update the rendering" at rendering opportunities, and "spin the event loop" and "pause" as far as a loop without a thread of its own can have them.

Not here: running script (a script engine plugs in through `ScriptEngine`), and everything "update the rendering" calls into (style, layout, paint, resize and intersection observers, animations, fullscreen): those are hooks the host supplies. No worker or worklet event loops yet, no `requestIdleCallback` idle periods, no long task reporting.

## Contract

Exposed to the browser engine (the document glue, bindings) and to script engines:

- `WindowEventLoop<Engine>`: a noncopyable struct owning the engine (`engine`) and everything else (`context`). `runNextTask()` is one run through the processing model; `invoke(_:arguments:)` invokes a callback the way Web IDL does with "report", followed by a microtask checkpoint when no script is running; `performMicrotaskCheckpoint()`.
- `EventLoopContext<Engine>`: the loop without its engine, which the engine gets `inout` while it runs script. Documents (`addDocument`, `setFullyActive`, `isFullyActive`, `timeOrigin(of:)`), `queueTask(on:document:steps:)`, `queueMicrotask(_:)`, `hasRunnableTask`.
- `ScriptEngine`: the seam a script engine implements. `invoke(_:arguments:context:)` calls a callback, `run(_:context:)` runs a job the engine queued as a microtask, `report(_:context:)` reports an exception, `release(_:)` drops a callback the loop no longer needs, and `finishMicrotaskCheckpoint(context:)` (optional) does the end of a checkpoint that belongs to the engine.
- `TaskSource`, `DocumentID`, `Microtask` (`.callback`, `.job`, `.steps`), `TaskSteps`, `CallbackArguments`, `DOMHighResTimeStamp`.
- `EventLoopClock`, with `ManualClock` for tests and `ContinuousEventLoopClock` for the app.

Consumed: nothing. The engine plugs in through `ScriptEngine`.

## Conformance

The web-platform-tests for the event loop (`html/webappapis/scripting/event-loops/`) and timers (`html/webappapis/timers/`) are script-driven and need a browser with a DOM. Their ordering expectations are ported by hand as deterministic tests against the fake engine in `Tests/EventLoopTests/FakeEngine.swift`; each test cites the upstream file and commit. There is no ratchet: a ported case either holds or the build fails.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **A checkpoint inside a task gives the task back.** "Perform a microtask checkpoint" sets the currently running task to each microtask and then back to null. A checkpoint also runs inside a task, after each callback the task invokes, and the rest of the task is still running then: a timer task goes on to reschedule its interval, which reads the currently running task's timer nesting level. So the loop restores the outer task after each microtask instead of setting null. Otherwise an interval whose callback queued a microtask would lose its nesting level and escape the 4 ms clamp.
- **An exception is reported after the checkpoint that follows the callback.** That is Web IDL's order for "invoke" with "report": clean up after running script (the checkpoint), then report. Reporting may run script (an `error` listener), so it is wrapped in its own prepare and clean up.
- **The engine finishes the checkpoint.** Steps 4 to 6 of "perform a microtask checkpoint" (notify about rejected promises, ClearKeptObjects) belong to the engine and bindings, so `ScriptEngine` has `finishMicrotaskCheckpoint(context:)`, with an empty default. It runs while the checkpoint flag is still set, as the standard orders it.
- **Tasks run oldest first across all queues.** The standard lets the loop pick any task queue with a runnable task. This takes the one whose first runnable task was queued earliest, so the order is deterministic and is the order things were queued. Rejected for now: priorities (user interaction or rendering first), which no test here needs and which a host can add later by replacing the choice in `TaskQueues`.
- **The engine reaches the loop through an `inout` context, not a reference.** The interpreter's heap is a noncopyable value passed `inout` (see `Packages/JSHeap/AGENT.md`), and so is `JSRuntime`. The loop owns the engine and passes it `inout` with the rest of the loop (`EventLoopContext`) `inout` beside it: two stored properties of one struct, so Swift's exclusivity checking proves at compile time that nothing else touches either while script runs. Rejected: a class the engine holds a reference to (a reference in the runtime that makes it non-`Sendable`, and run-time exclusivity checks on every access); an outbox the loop drains after each call (`setTimeout` must return its ID while script runs).
- **The loop holds the engine's handles, not its values.** A callback or job is the engine's associated type, which the interpreter makes a persistent root or a table index, so the loop never holds a `JSValue` across a safepoint and the engine still collects only where it chooses. The loop calls `release(_:)` when it drops a callback.
- **A task is `EventLoopTask`.** Naming it `Task` would hide Swift's `Task` in every file that imports the module.
- **The package is `EventLoop`; the type is `WindowEventLoop`.** Neither Foundation nor Dispatch has an `EventLoop` type (Foundation has `RunLoop`), and the standard's name for this loop is "window event loop". Giving the type the module's name would make every module-qualified name in the package ambiguous; worker event loops can come later as another type.
- **Times are `Duration`s on an `EventLoopClock`.** Exact arithmetic, so timer order never depends on floating-point rounding; script sees `DOMHighResTimeStamp` milliseconds relative to its window's time origin.
