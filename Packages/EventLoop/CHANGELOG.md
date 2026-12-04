# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- `MainActorHost`, which drives a loop on the main actor for the app, with frames of its own or from the app's display link.

- Rendering opportunities and "update the rendering" with a hook per step, animation frame callbacks per document with cancellation, discarding documents, "spin the event loop" and "pause" with continuations, and a fake display in the deterministic host. Ordering cases from WPT's animation frame tests.

- Timers: the timer initialization steps with nesting levels and the 4 ms clamp, `setTimeout`, `setInterval`, clearing, "run steps after a timeout" counting only fully active time, and a deterministic host on a manual clock. Ordering cases from WPT's event loop and timers tests.

- Task queues per task source, the processing model's task selection, the microtask queue, "perform a microtask checkpoint" with its reentrancy guard, and the `ScriptEngine` protocol a script engine plugs into.
- Generated the EventLoop package.
