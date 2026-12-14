# Stylesheets are loaded through an asynchronous protocol the caller implements

Style decides what to load and where it goes; the caller resolves URLs, fetches, and decodes, behind `StylesheetLoading.loadStylesheet(url:baseURL:) async -> FetchedStylesheet?`.
Asynchronous, because fetching waits on the network and the engine's callers are asynchronous already; a synchronous protocol would make the loader block a thread per fetch.
URLs stay strings: `baseURL` is the importing stylesheet's URL as the loader returned it, or nil for the document's base URL (a `link`, or an `@import` in a `style` element), so Style needs no URL package.
An imported stylesheet's items take the place of its `@import` (CSS Cascading and Inheritance 5, section 2: "as if they were written in place of the @import rule"), with the import's media as a condition on each item and the import's layer around them, declared where the import stood; anonymous layers of an imported stylesheet are renumbered past the importer's.
`supports()` is evaluated while reading, and a false one drops the import ("is not loaded").
A failed fetch, or an import of a stylesheet it is already inside (a cycle), is left out; chains stop at 16 imports.
`link` elements count when HTML, `rel` has `stylesheet` and not `alternate`, `href` is not empty, `disabled` is absent, and `type` is absent or `text/css`; their `media` limits the stylesheet, and they take their place in tree order among `style` elements.
The synchronous `styleDocument` and `authorStylesheets(in:document:)` are unchanged and load nothing.
Fetches run one after another, in document order; parallel fetching, preloading, and render-blocking are the loader's and the engine's to add.
Rejected: returning the list of URLs for the caller to fetch and pass back, which makes every caller rebuild the import tree and its cascade positions.
