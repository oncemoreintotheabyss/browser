# PageScripts

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The page's `script` elements (milestone E-13, issue #419): which ones run, when, and in which realm. It prepares each parser-inserted HTML `script` element as the HTML standard's "prepare the script element" says, as far as classic scripts go, and runs it through a `ScriptEngineInterface` realm at the parser's pause after `</script>`, or after parsing for `defer` and `async` scripts.

Not here: fetching (the caller fetches what `ExternalScripts` lists), the script engine (any `PageScriptEngine`), events on `script` elements (`load`, `error`, #421), the event loop (#422), module scripts and import maps, and `document.write`.

## Contract

Exposed:

- `ExternalScripts.sources(in:document:)`: the `src` values, as written, of the external classic scripts of a document parsed without scripts, in tree order, each once. The caller resolves and fetches them.
- `PageScriptRunner`: a `@MainActor` `ScriptElementHandling` for `DocumentTree.parseDocument(_:isScriptingEnabled:scripts:)`, made with a realm, the document's URL, the fetched scripts by `src`, and where to report uncaught exceptions. `finishParsing()` runs the `defer` scripts, then the `async` ones. Given the realm's `DocumentHost` (`document:`), it lends the tree being parsed to the host while each script runs and sets the host's document; call `finishParsing(in:)` with the parsed tree then, so the last scripts see it too.
- `ScriptType`: classic, module, import map, or data block, from `type` and `language`.

Consumed: `DOMTree` and `NodeID` from `DOM`; `DocumentTree` and `ScriptElementHandling` from `DocumentParser`; `ScriptRealm`, `ScriptSource`, `ScriptError`, and `DocumentHost` from `ScriptEngineInterface`.

## Conformance

`html/semantics/scripting-1/the-script-element` in web-platform-tests is script-driven: it needs bindings and events first. Until then, `Tests/Fixtures/Pages/script-kinds.html` has one `script` element of each kind the preparation steps tell apart, and the tests check which run and in what order, with a fake realm.

## Decisions

Newest first. What was chosen, what was rejected, and why.

### External scripts are fetched before the parse that runs them

The parser is not incremental and its script handler is synchronous (see `DocumentParser`'s Decisions), so a page is parsed once without scripts, `ExternalScripts` lists what that parse found, the caller fetches it all, and a second parse runs the scripts from memory at the same pauses. Scripts see the document as far as it was parsed, as they should. Differences from a browser: a script that another script inserts is not fetched (none can be inserted yet), and a `<base>` after a script affects how the caller resolves it. Rejected: running every script after parsing, which shows scripts nodes that come after them.

### `async` scripts run after the `defer` ones

An `async` script runs when it has been fetched, in a task; here every script has been fetched before parsing, and there is no event loop yet (#422), so they run once parsing is done, in document order, after "the end" runs the `defer` scripts. A browser could run one earlier, between the parser's tasks; no page may depend on either order.

### Only classic scripts in the HTML namespace

Module scripts and import maps are prepared to nothing, as data blocks are, and `nomodule` scripts do not run, as the standard says for a browser that supports modules. SVG `script` elements do not run either.
