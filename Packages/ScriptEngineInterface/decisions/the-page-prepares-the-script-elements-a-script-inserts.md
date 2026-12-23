# The page prepares the script elements a script inserts

A `script` element a script inserts runs through the page, as the parser's scripts do: `PageScripts` decides which scripts run, and the page fetches them; the engine never does.
The engine only knows when such an element becomes connected, so it hands the page the element, with its `src` resolved against the document's base URL as the bindings resolve every URL, and the page calls back to run the script in the element's realm and to fire `load` or `error`.
"Already started" is the engine's to keep: the bindings see every insertion a script makes and every fragment `innerHTML` and `DOMParser` parse, while the parser's scripts are already started when the page runs them.
Rejected: the engine fetching and running the script itself through the host's fetcher, which would put choosing and fetching scripts in the engine.
Rejected: handing the page the realm to run the script in, which the bindings do not hold; the preparation's `run(_:)` reaches it, and reports an uncaught exception at the element's window.
