# A frame's referrer policy is read here from its header and meta elements

(#2411).
`DocumentReferrerPolicy` parses a frame response's `Referrer-Policy` header and applies HTML's `<meta name="referrer">` steps, with the legacy keywords, against the Referrer Policy standard's list of tokens.
Fetch parses the header too, but this package cannot depend on Fetch, whose tests depend on it; the token list is the only thing the two share.
Rejected: a parsing protocol the caller passes in, as for URLs and MIME types; one set of eight tokens does not earn another seam in `run(...)`.
The page's own header policy is not read here: the caller, whose fetcher knows the page's headers, passes it to `run(referrerPolicy:)`, so its srcdoc documents inherit it (#2413).
Rejected: reading the `.headers` file beside the page here; that is the server's part, which the caller's fetcher already plays.
