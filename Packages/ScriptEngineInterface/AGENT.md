# ScriptEngineInterface

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The seam between the rendering engine and a JavaScript engine (milestone E-13, issue #419): what the renderer asks of any script engine, with no type of either side in it. JavaScriptCore implements it in `JavaScriptCoreEngine`; the project's own engine will implement it in a package of its own. See "Two seams, not one" in `project/PLAN.md`.

Not here: the DOM bindings (each engine has its own, between it and `DOM`), the event loop (`EventLoop`, whose `ScriptEngine` protocol an engine implements as well), and deciding which `script` elements run (the page's glue).

## Contract

Exposed, all plain data or `@MainActor` protocols:

- `PageScriptEngine`: `makeWindowRealm(console:)` makes a realm for one document.
- `ScriptRealm`: `runClassicScript(_:) throws(ScriptError)`, "run a classic script" with "rethrow errors" false: an uncaught exception comes back for the caller to report.
- `ScriptSource`: text, URL, and the line it starts on.
- `ScriptError`: message, URL, line, and column of an uncaught exception.
- `ConsoleMessage`, `ConsoleLevel`, and `ConsoleSink`, where a realm's `console` output goes.

Consumed: nothing.

## Conformance

None of its own: the engines' packages and the page glue are tested against what scripts do.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### Main actor protocols, plain data across them

Realms and engines are `@MainActor`: the DOM they will reach through bindings is the page's, and the page lives on the main actor in `SwiftEngine`. JavaScriptCore's objects are not `Sendable`, and the project's own engine keeps a noncopyable heap; a main actor class wraps either. What crosses the seam is plain `Sendable` data (`ScriptSource`, `ScriptError`, `ConsoleMessage`), never an engine's value type. Rejected: an `evaluate` that returns a script value, which would need a value type of the seam's own and is only wanted by tests; tests observe scripts through the console instead.

### The name is `PageScriptEngine`

`EventLoop` already has a `ScriptEngine` protocol (its callbacks, jobs, and exceptions), which an engine also implements. A second `ScriptEngine` would make every file that imports both ambiguous.
