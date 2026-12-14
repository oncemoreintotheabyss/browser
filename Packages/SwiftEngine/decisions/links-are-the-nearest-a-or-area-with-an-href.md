# Links are the nearest `a` or `area` with an `href` that is the hit node or an ancestor, resolved with `WebURL` against the document's base URL (the first `base` with an `href`, as the HTML standard says, unless the document's CSP `base-uri` blocks it: `LinkResolver(cspList:)`, given the document's list by `RenderedPage` and the stylesheet and image loaders; issue 329)

`http` and `https` are followed from any page; `file` only from a `file` page, as browsers keep network pages away from local files; every other scheme (`mailto:`, `javascript:`, `data:`) is ignored and gets no pointing hand.
