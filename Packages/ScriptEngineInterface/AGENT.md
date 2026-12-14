# ScriptEngineInterface

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The seam between the rendering engine and a JavaScript engine (milestone E-13, issue #419): what the renderer asks of any script engine, with no type of either side in it. JavaScriptCore implements it in `JavaScriptCoreEngine`; the project's own engine will implement it in a package of its own. See "Two seams, not one" in `project/PLAN.md`.

Not here: the DOM bindings (each engine has its own, between it and `DOM`), the event loop (`EventLoop`, whose `ScriptEngine` protocol an engine implements as well), and deciding which `script` elements run (the page's glue).

## Contract

Exposed, all plain data or `@MainActor` protocols:

- `PageScriptEngine`: `makeWindowRealm(console:document:)` makes a realm for one document; `makeWindowRealm(console:)` makes one with no document.
- `ScriptRealm`: `runClassicScript(_:) throws(ScriptError)`, "run a classic script" with "rethrow errors" false: an uncaught exception comes back for the caller to report.
- `ScriptSource`: text, URL, and the line it starts on.
- `ScriptError`: message, URL, line, and column of an uncaught exception.
- `ConsoleMessage`, `ConsoleLevel`, and `ConsoleSink`, where a realm's `console` output goes.
- `DocumentHost`: the page's `DocumentTree` and `Document` node while scripts can run, which an engine's DOM bindings read and change, with `lending(_:_:)` for whoever holds the tree `inout`; and the page's `SelectorParsing` (for `querySelector()`, `matches()`, `closest()`) and `ComputedStyleReading` (for `getComputedStyle()`), and optionally its `TimerScheduling` (for `setTimeout()` and `setInterval()`: the page's event loop says when a timer is due, the engine keeps and runs the handler), and its `FetchHeaderRules` (for the `Headers` class: the Fetch Standard's header name, value, guard, and combining rules, over `HeaderEntry` lists), and its `URLParsing` (for `Request` and `Response.redirect()`: the URL Standard's parser, giving a `ParsedURL`'s `href`, `origin`, and whether it has credentials), and its `ResourceFetching` (for `fetch()`: the page fetches a `ResourceRequest` and calls back once, as a task, with a `ResourceResponse` or nil for a network error).
- `ResourceRequest`: method, URL, header list, body bytes (nil for none), and the `Request`'s mode, credentials, cache, redirect, referrer, referrer policy, and integrity, as the Fetch Standard's strings. `ResourceResponse`: type, status, status text, header list, body bytes, and URL list (`url`, `isRedirected`).

Consumed: `DOMTree`, `NodeID`, `DOMError`, and `ElementSelector` from `DOM`; `DocumentTree` from `DocumentParser`.

## Conformance

None of its own: the engines' packages and the page glue are tested against what scripts do.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### `fetch()` hands the page plain data and gets a whole response back through a callback

`ResourceFetching` takes the request the `Request` constructor made and answers once, through a completion the page calls as a task of its event loop, as `TimerScheduling` fires timers: the page decides when the response's task runs, so a test runner can run it on a virtual clock. Rejected: an `async` method, whose answer would resume in a task the page cannot order against its timers. The response is already filtered and its body read whole: no streaming bodies, upload streams, or aborting a request in flight yet; an aborted `fetch()` rejects at once and drops the answer when it comes.

### The `Headers` class applies Fetch's rules through stateless questions

`FetchHeaderRules` asks the page's Fetch implementation only the questions the `Headers` class's algorithms ask (is this a header name, does this guard drop it, combine this list); the engine keeps the list and the guard, and passes the list by value when it needs one combined. Fetch then needs no engine and the seam no Fetch. Rejected: lists kept in Swift behind handles, a stateful seam that every engine would have to keep in step with its objects' lifetimes.

### Timers are scheduled by the page through a small protocol

A realm's `setTimeout()` needs the page's event loop, and `EventLoop` gives an engine its context only while the loop itself runs the engine, which a script run from the parser is not. `TimerScheduling` asks the page only to say when a timer is due; the engine keeps the handler. The app backs it with `EventLoop` (#422); a test runner can back it with a clock of its own. Rejected: making realms `EventLoop` engines now, which needs the page glue to run every script inside the loop first.

### Bindings reach the page through a host that is lent the tree

A binding called from a script must read and change the tree the page has, but `DocumentTree` is a value and the parser holds it `inout` while a script runs. `DocumentHost` is a `@MainActor` class the realm keeps; `PageScriptRunner` swaps the tree into it for each script and back out (`lending(_:_:)`), so nothing copies the nodes. Selectors and computed style are protocols the page implements with the engines it styles with, so neither this package nor a script engine depends on `Selectors` or `Style`. The seam now depends on `DOM` and `DocumentParser`, as issue 420's design note expected; it still names no type of either script engine. Rejected: a protocol per DOM operation (hundreds of methods, all of them already `DOMTree`'s), and bindings that keep their own copy of the tree.

### Main actor protocols, plain data across them

Realms and engines are `@MainActor`: the DOM they will reach through bindings is the page's, and the page lives on the main actor in `SwiftEngine`. JavaScriptCore's objects are not `Sendable`, and the project's own engine keeps a noncopyable heap; a main actor class wraps either. What crosses the seam is plain `Sendable` data (`ScriptSource`, `ScriptError`, `ConsoleMessage`), never an engine's value type. Rejected: an `evaluate` that returns a script value, which would need a value type of the seam's own and is only wanted by tests; tests observe scripts through the console instead.

### The name is `PageScriptEngine`

`EventLoop` already has a `ScriptEngine` protocol (its callbacks, jobs, and exceptions), which an engine also implements. A second `ScriptEngine` would make every file that imports both ambiguous.
