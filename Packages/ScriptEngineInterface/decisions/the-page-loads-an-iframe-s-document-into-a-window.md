# The page loads an iframe's document into a window the engine makes

An iframe's document is fetched, parsed, and has its scripts run by the page, which already does all three for its own document (`PageScripts` decides which scripts run; the engine never does).
Only the engine can make a window realm in its context group with the right `parent`, so the page asks the `FrameNavigation` for one when it has the response, and gets back a realm and an empty `DocumentHost` to parse into.
The engine decides when an iframe navigates, resolves `src`, and fires the iframe's `load` when the page calls `finish()`.
Rejected: handing the page only a URL and taking back markup for the engine to parse, which would put script elements and fetching in the engine.
Rejected: the engine making the new window when the navigation starts, which would replace the about:blank window before the response arrives, while the page's scripts can still see it.
