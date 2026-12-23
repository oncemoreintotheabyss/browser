# Location parses its URL against the document's base URL

`Location`'s `href` setter, `assign()`, and `replace()` parse their URL against the base URL of the location's own document, as `window.open()` does.
HTML parses it relative to the entry settings object, the realm of the script that called; the bindings only know which realm the host last called (see the `postMessage()` decision), not which one a script that reaches into a frame belongs to.
An iframe's about:blank document takes its creator's base URL, so a parent setting its new frame's `location` resolves the same way either way.
Rejected: resolving against the entry window the host last set, which is wrong as soon as one realm's script calls into another's.
A navigation by `location` loads the URL as a new `src` would: there is no fragment navigation within the same document, no history entry, and `replace()` behaves as `assign()`.
