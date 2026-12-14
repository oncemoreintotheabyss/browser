# Linked and imported stylesheets are read from the file system by `FileStylesheetLoader`: a `link`'s URL resolves against the HTML file's URL (not a `base` element's), an `@import`'s against its stylesheet's, only `file` URLs are read, and the bytes are decoded by CSSParser's `CSSStylesheetDecoding` with the page's encoding as the fallback; a file that cannot be read is left out

Style's loading is asynchronous, so `styledTree(ofHTMLFile:)` and `png(of:)` are too; the tool's top-level code awaits them.
Rejected: fetching `http` links, which would make a local rendering depend on the network.
