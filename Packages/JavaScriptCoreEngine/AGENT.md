# JavaScriptCoreEngine

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The system's JavaScriptCore behind `ScriptEngineInterface`'s `PageScriptEngine` (milestone E-13, issue #419): the bootstrap script engine that runs page scripts until the project's own engine replaces it. A realm is a `JSContext` with `window`, `self`, and `frames` naming its global object, and a `console`.

The DOM bindings (#420): `Node`, `Element`, `HTMLElement`, `Document`, `DocumentType`, `DocumentFragment`, the `CharacterData` nodes, `NodeList`, `HTMLCollection`, `DOMException`, the window's `document`, `parent`, `top`, `opener`, its named elements, and `getComputedStyle()`, over the page's tree in its `DocumentHost`. Events (part of #421): `Event`, `CustomEvent`, `ErrorEvent`, `EventTarget` for nodes, the window, and `new EventTarget()`, with dispatch through the tree to the window, and "report an exception" as an `error` event at the window. Timers: `setTimeout()`, `setInterval()`, and their clearing when the host has a `TimerScheduling`, and `queueMicrotask()` on JavaScriptCore's own microtask queue, which it drains when a call into it returns. Fetch's `Headers` class when the host has `FetchHeaderRules` (#1034): the list and the guard are kept in JavaScript, the rules come from the page's Fetch. `Response`, with the `Body` mixin for bodies held whole (null, strings, buffer sources, `Blob`, `FormData` as multipart/form-data, `URLSearchParams`) and for `ReadableStream` bodies; `body` is a stream made on first ask, and `Response.redirect()` only with `URLParsing`. `Request` when the host also has `URLParsing`, resolving against the document's URL, its `signal` following the one it is given. `Blob` and `File` (#1451), their bytes held whole, without `stream()`. `FormData`, not made from a form. `URLSearchParams`, standing alone: there is no `URL` object (#975). `AbortController` and `AbortSignal`, with `AbortSignal.timeout()` only when the host has timers. `ReadableStream` with its default controller and reader, `tee()`, and async iteration: a `"bytes"` stream runs as a default stream, with no BYOB reader. `WritableStream` with its default controller and writer, and `pipeTo()` and `pipeThrough()` into one (#1473); there is no `TransformStream`. `TextEncoder`, which only writes UTF-8; `TextDecoder` needs every encoding and waits for TextEncoding (#808). `fetch()` when the host has `ResourceFetching` (#1466): the page's fetcher answers a filtered response with its body read whole, and `Response`'s `url` and `redirected` come from its URL list. Streamed bodies and aborting a fetch in flight are #1483.

Not here yet: the element interfaces (#1385), live collections (#1384), the DOM members the first bindings leave out (#1388), freeing unreachable nodes (#1386), the events the engine fires (`load`, input, focus: #421), event handler attributes (`onclick`), `requestAnimationFrame()`, and the app's event loop behind `TimerScheduling` (#422). Not here ever: choosing which scripts run, fetching them, or anything that knows about `script` elements; that is the page glue's.

## Contract

Exposed: `JavaScriptCoreEngine`, a `@MainActor` `PageScriptEngine`. Everything else is internal. A realm made with a `DocumentHost` reads and changes the page through it; one made without has a null `document` and no DOM interfaces.

Consumed: `ScriptEngineInterface`; `DOMTree`, `NodeID`, `DOMError`, and `NodeOrString` from `DOM`; `DocumentTree`'s fragment parsing and serialization from `DocumentParser`; and the system's `JavaScriptCore` framework.

## Conformance

None of its own: JavaScriptCore is Apple's, and the DOM's conformance is measured by web-platform-tests pages through the testharness adapter (#1343). Tests in `Tests/JavaScriptCoreEngineTests` run fixture scripts from `Tests/Fixtures/Scripts`, some against the page `Tests/Fixtures/Pages/bindings.html`, and check what they print and throw. Their selectors and computed style are fakes (`FakeSelectors.swift`), since the real ones are the page's.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### fetch() answers through a completion, not an async call

The page's `ResourceFetching` answers through a completion that the page runs as a task, so answers are ordered against its timers (#1466). Rejected: an `async` method, which would resume on whatever executor finishes it, outside the page's task order. An aborted `fetch()` rejects at once and drops the late answer. Bodies cross Swift and JavaScript as byte strings, one character per byte, as header values already do.

### The fetch() classes' companions are plain JavaScript

`Blob`, `File`, `FormData`, `URLSearchParams`, `ReadableStream`, `AbortSignal`, `TextEncoder`, the multipart/form-data codec, and MIME type parsing for `blob()` and `formData()` are binding scripts with no natives (#1451). They work on strings and bytes the realm already has. Rejected: reaching WebURL, FormEncoding, and MIMESniffing through new `DocumentHost` seams, as #975 planned for `URLSearchParams`: a contract change per interface, for algorithms of a few dozen lines. The cost is a second copy of the urlencoded parser and the MIME type parser, checked by the same web-platform-tests through Fetch's harness ratchet. Rules that belong to a package with state or policy (header validity, URL parsing) still come through seams.

### The window's EventTarget methods are its own properties

Listeners live in the binding scripts (a `WeakMap` from target to its list), so any object can be a target and dispatch is JavaScript, as the rest of the bindings are. The window cannot inherit from `EventTarget.prototype` (its prototype cannot change; see "Named elements are accessors on the global object"), so `addEventListener`, `removeEventListener`, and `dispatchEvent` are copied onto it, and `window instanceof EventTarget` is false.

### The DOM interfaces are JavaScript over native functions that take node handles

Each interface is a class in `Sources/JavaScriptCoreEngine/Bindings/`, one script per interface or mixin, run once per realm in the order `DOMBindings.scripts` lists (an interface after what it extends or includes). The scripts call native functions (`DOMBindings+*.swift`) that never reach page scripts; nodes cross as integer handles, and the scripts keep one wrapper per handle, so a node is the same object every time. Prototype chains, accessors, `instanceof`, and brand checks are then plain JavaScript, and a native function is a few lines over `DOMTree`. Rejected: `JSExport` classes (a method with two arguments gets a mangled name without `JSExportAs`, which Swift lacks; properties become per-object, not prototype accessors), and a `JSClassRef` per interface through the C API (much more code for each member).

### Named elements are accessors on the global object

A browser puts the window's named properties on an object in the global's prototype chain. JavaScriptCore refuses to change a global object's prototype ("immutable prototype object"), even through `JSObjectSetPrototype`. So before each script runs, every ID in the document gets a configurable accessor on the global unless the global already has that name; a script's own `var`, `let`, `function`, or assignment of the name replaces it. An element given an ID during a script is not reachable by name until the next script.

### Collections are snapshots

`childNodes`, `children`, and `getElementsBy*()` are made when read and do not follow the tree (#1384).

### Scripts are evaluated through JavaScriptCore's C API

`JSContext.evaluateScript(_:withSourceURL:)` has no starting line, so an inline script's errors would count lines from its own first line. `JSEvaluateScript` takes one, so errors in inline scripts give lines of the document, as browsers do. The exception comes back through its out parameter rather than `JSContext.exceptionHandler`, so each call's exception belongs to that call. JavaScriptCore's own error objects carry `line`, `column` (the column of a call is its parenthesis), and `sourceURL`; a thrown value that is not an error gives its string only.

### One virtual machine per engine, one context per realm

Every realm an engine makes shares its `JSVirtualMachine`: one heap and collector, as one browsing context group has. Values must not cross between realms of different engines, which JavaScriptCore forbids anyway.

### `window` is a read-only data property

The standard's `window` is a [LegacyUnforgeable] getter, and `self` and `frames` are [Replaceable] getters. Data properties behave the same for scripts that read them, and `window` cannot be reassigned or deleted; `self` and `frames` can be. Getters come with the generated bindings (#420).

### The console prints strings and accepts every method

`log`, `info`, `warn`, `error`, `debug`, and the printing methods (`dir`, `table`, `trace`, `group`) convert each argument with ToString and join them with spaces; `assert` prints "Assertion failed" when its condition is falsy. Format specifiers (`%s`, `%o`, `%c`) are not applied, and objects print as `[object Object]`. Methods that keep state (`count`, `time`, `groupEnd`, `clear`) exist and do nothing, so a page that calls them does not stop with a `TypeError`.
