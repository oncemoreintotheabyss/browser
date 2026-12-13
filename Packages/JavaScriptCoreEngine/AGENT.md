# JavaScriptCoreEngine

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The system's JavaScriptCore behind `ScriptEngineInterface`'s `PageScriptEngine` (milestone E-13, issue #419): the bootstrap script engine that runs page scripts until the project's own engine replaces it. A realm is a `JSContext` with `window`, `self`, and `frames` naming its global object, and a `console`.

Not here yet: DOM bindings (#420), events (#421), and the event loop's `ScriptEngine` with timers and microtasks (#422). Not here ever: choosing which scripts run, fetching them, or anything that knows about `script` elements; that is the page glue's.

## Contract

Exposed: `JavaScriptCoreEngine`, a `@MainActor` `PageScriptEngine`. Everything else is internal. A realm keeps the `DocumentHost` it is made with, which its DOM bindings (#420) read the page through.

Consumed: `ScriptEngineInterface`, and the system's `JavaScriptCore` framework.

## Conformance

None of its own: JavaScriptCore is Apple's. Tests in `Tests/JavaScriptCoreEngineTests` run fixture scripts from `Tests/Fixtures/Scripts` and check what they print and throw.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### Scripts are evaluated through JavaScriptCore's C API

`JSContext.evaluateScript(_:withSourceURL:)` has no starting line, so an inline script's errors would count lines from its own first line. `JSEvaluateScript` takes one, so errors in inline scripts give lines of the document, as browsers do. The exception comes back through its out parameter rather than `JSContext.exceptionHandler`, so each call's exception belongs to that call. JavaScriptCore's own error objects carry `line`, `column` (the column of a call is its parenthesis), and `sourceURL`; a thrown value that is not an error gives its string only.

### One virtual machine per engine, one context per realm

Every realm an engine makes shares its `JSVirtualMachine`: one heap and collector, as one browsing context group has. Values must not cross between realms of different engines, which JavaScriptCore forbids anyway.

### `window` is a read-only data property

The standard's `window` is a [LegacyUnforgeable] getter, and `self` and `frames` are [Replaceable] getters. Data properties behave the same for scripts that read them, and `window` cannot be reassigned or deleted; `self` and `frames` can be. Getters come with the generated bindings (#420).

### The console prints strings and accepts every method

`log`, `info`, `warn`, `error`, `debug`, and the printing methods (`dir`, `table`, `trace`, `group`) convert each argument with ToString and join them with spaces; `assert` prints "Assertion failed" when its condition is falsy. Format specifiers (`%s`, `%o`, `%c`) are not applied, and objects print as `[object Object]`. Methods that keep state (`count`, `time`, `groupEnd`, `clear`) exist and do nothing, so a page that calls them does not stop with a `TypeError`.
