# A stylesheet link is fetched by the bindings, not a page seam

A `link` a script connects fetches its stylesheet through the host's `ResourceFetching` from `Bindings/HTMLLinkElement.js`, as an `img` and a media element do (#2493).
Icon and preload links go the same way (#3909); an icon fires no event, as the HTML Standard gives it none.
Rejected: a `StyleSheetLinkLoading` seam in `ScriptEngineInterface` that hands the link to the page, as `ScriptElementLoading` does for scripts.
A script needs the page to run it in the realm; a stylesheet only needs fetching and an event, which the bindings can do with what the host already has, and a seam would be a contract change for no gain yet.
When the page applies the sheet to its style (#2504), what it needs is the sheet's text, which can be added then.
Without the page's `MIMETypeParsing`, the answer's type is not checked, as an image loads any answer without a decoder.
