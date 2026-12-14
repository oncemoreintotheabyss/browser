# Cookies come from a `CookieStore` the caller gives `Fetcher`, optional

`nil` is the standard's "user agent configured to disable cookies", so tests and callers that want none pass nothing; the store is a protocol, so a private window and a profile can use different stores.
A store that throws is treated as having no cookies and storing none: a broken store should not fail a page load.
`Set-Cookie` values are passed one at a time from the unfiltered header list, never combined, and stored in HTTP-network-or-cache fetch right after the network returns, so each redirect hop stores its cookies against its own URL before the next hop asks for them.
"Top-level navigation" is mode "navigate" with destination "document" (an iframe's is "iframe").
