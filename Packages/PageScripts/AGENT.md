# PageScripts

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The page's `script` elements (milestone E-13, issue #419): which ones run, when, and in which realm.
It prepares each parser-inserted HTML `script` element as the HTML standard's "prepare the script element" says, as far as classic scripts go, and runs it through a `ScriptEngineInterface` realm at the parser's pause after `</script>`, or after parsing for `defer` and `async` scripts.

Not here: fetching (the caller fetches what `ExternalScripts` lists), the script engine (any `PageScriptEngine`), events on `script` elements (`load`, `error`), the document's `load`, the event loop (#422), module scripts and import maps, and `document.write`.

## Contract

Exposed:

- `ExternalScripts.sources(in:document:)`: the `src` values, as written, of the external classic scripts of a document parsed without scripts, in tree order, each once.
  The caller resolves and fetches them.
- `PageScriptRunner`: a `@MainActor` `ScriptElementHandling` for `DocumentTree.parseDocument(_:isScriptingEnabled:scripts:)`, made with a realm, the document's URL, the fetched scripts by `src`, and where to report uncaught exceptions.
  `externalScripts` can be set between scripts, by a caller that fetches each as the parser reaches it.
  `finishParsing()` runs the `defer` scripts, then the `async` ones.
  Each `ScriptSource` it runs carries its `script` element, for `document.currentScript`.
  Given the realm's `DocumentHost` (`document:`), it lends the tree being parsed to the host while each script runs and sets the host's document; call `finishParsing(in:)` with the parsed tree then, so the last scripts see it too.
  It also sets the host's `readiness` (loading, then interactive before the `defer` scripts) and has `DOMContentLoaded` fired after the last script; whoever knows what the document waits for calls `DocumentHost.finishLoading()` for `load` (#3015).
- `ScriptType`: classic, module, import map, or data block, from `type` and `language`.

Consumed: `DOMTree` and `NodeID` from `DOM`; `DocumentTree` and `ScriptElementHandling` from `DocumentParser`; `ScriptRealm`, `ScriptSource`, `ScriptError`, and `DocumentHost` from `ScriptEngineInterface`.

## Conformance

`html/semantics/scripting-1/the-script-element` in web-platform-tests is script-driven: it needs bindings and events first.
Until then, `Tests/Fixtures/Pages/script-kinds.html` has one `script` element of each kind the preparation steps tell apart, and the tests check which run and in what order, with a fake realm.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
