# The Cookie Store API's algorithms are written here, as ScriptCookieStore

(issue 1620, for 1212).
The method steps of `get()`, `getAll()`, `set()`, and `delete()`, after argument conversion, and "query cookies", "set a cookie", and "delete a cookie" run in this package: `ScriptCookieStore` for the method steps, and the jar (`ScriptCookieSetting`) for "set a cookie", so its checks and the storage model run in one step on the store's actor.
A script engine's binding converts arguments and settles promises; the page glue only connects the two.
"Set a cookie" builds the parsed cookie directly and hands it to the storage model, instead of writing a `Set-Cookie` string for the parser: a `path` or `domain` option may hold a `;`, which a string would split.
Rejected: the algorithms in the binding (each engine would need its own copy) or in the page glue (the app and every test page would need one).
