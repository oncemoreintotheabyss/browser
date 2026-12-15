# The Cookie Store API crosses as its converted dictionaries, with its method steps on the page's side

(issue 1623, for 1212).
`CookieStoreAccess` takes each method's arguments after Web IDL conversion, as plain copies of `CookieStoreGetOptions`, `CookieInit`, and `CookieStoreDeleteOptions`, and answers with the list or a rejection.
Everything after conversion, from the opaque-origin check to "set a cookie", is Cookies' `ScriptCookieStore`, so a second engine needs no copy of it.
The answer comes through a completion, as `ResourceFetching`'s does, because the cookie stores are actors and the page decides when an answer runs as a task.
Rejected: a synchronous seam (the stores cannot answer without awaiting), and passing a `Set-Cookie` string (a `path` or `domain` option can hold a `;`).
