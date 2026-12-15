# A URL crosses the seam as its serialization, with its attributes beside it

A `URL` object keeps its URL as the `ParsedURL` the page's parser gave, and a setter hands the page that URL's `href`, the attribute, and the new value, and gets the changed URL back (issue 975).
This works because the URL Standard's serializer round-trips: parsing a URL's serialization gives the same URL, which WebURL's tests check over every URL of the suite.
The attributes are computed once by the page's URL implementation, so the engine reimplements none of their rules.
Rejected: URL records kept in Swift behind handles, a stateful seam whose records every engine would have to free with its objects, for the same reason `Headers` keeps its list on the engine's side.
Rejected: an initializer that must be given every attribute, which SwiftLint's parameter count forbids; they default to empty, and a page that only resolves URLs (for `Request`) can leave them out.
