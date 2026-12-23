# A document's referrer policy is its host's, which the page sets

(#2411).
`DocumentHost.referrerPolicy` holds the referrer policy of the host's document's policy container, as a Referrer Policy token, and `ResourceClient` carries it with the document's URL on every request.
The page sets it, from the document's response and its `<meta name="referrer">` elements; the engine only reads it, and gives an iframe's initial about:blank window its creator's.
Rejected: keeping it in `DOM` beside the document's URL and origin; the policy container is HTML's, not the DOM's, and only the page and the engine read it.
Rejected: the engine resolving a request's referrer itself; "determine request's referrer" is Fetch's, and the fetcher needs the client to run it.
