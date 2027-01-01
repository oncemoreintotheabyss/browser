# Linked and imported stylesheets are loaded once per document, after parsing and before the first render, so a resize fetches nothing

Style loads them all at once.
A page waits for them up to `PagePreparation.timeLimit` (one second; issue 706): when some are still loading then, it is shown with the stylesheets that have arrived (`ArrivingStylesheets` keeps each as it lands), stays loading, and is rendered again when the rest land.
A new navigation or Stop drops what is still loading; Stop keeps the page as shown.
`renderer.preparationCount` counts committed documents and late arrivals, so a resize render begun before them is dropped.
The same second is how long the page's scripts wait for them, counted once, from when they start loading (issue 4018): HTML has a script wait for every stylesheet before it, however long, which would keep a page with one hung stylesheet from being shown at all.
A script that runs without one reads the style it gives once it has landed.
Rejected: running the scripts at once and giving them the stylesheets as they land, since what a script measures as the page loads it then keeps.
Rejected: stopping the parse at each script for the stylesheets before it; waiting for all of them first costs only the time of one that no script waits for.
Rejected: a limit per stylesheet (the page would still wait for the sum of the slow ones' limits), and rendering again as each stylesheet lands (several restyles where one does).
One second is a starting guess, not measured: short enough that a hung stylesheet does not look like a hung page.
The request is HTML's for a `link`: destination `style`, mode `no-cors`, credentials `include`, the document's origin, and the document (or the importing stylesheet) as the referrer, under the default referrer policy, since neither the response's `Referrer-Policy` header nor `<meta name=referrer>` reaches the page yet.
A cross-origin response is opaque, and its internal response is read, as user agents do for stylesheets.
With Fetch's `Fetcher` the requests share the engine's cookie store.
Rejected: adding a request-taking method to DocumentLoader's `HTTPTransport` (a contract change in another package for one caller); the page reaches Fetch's `Fetcher` through `FetchTransport` instead, and a test transport serves stylesheets by URL alone.
