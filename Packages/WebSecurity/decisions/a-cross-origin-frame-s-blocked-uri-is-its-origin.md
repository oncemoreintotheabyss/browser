# A cross-origin frame's blocked URI is its origin alone

(issue 2641), read at `w3c.github.io/webappsec-csp` on 2026-12-30.
A violation for a request that navigates a frame to an `http` or `https` URL of another origin than the policy's holds that URL's origin, not the URL.
CSP's "create a violation object for request" takes the request's whole URL for every destination.
Upstream's `frame-src-blocked-path-matching.sub.html` and `report-only-cross-origin-frame.sub.html` expect the origin, and Chrome, Firefox, and Safari pass both.
The frame's own document may have started the navigation, so the whole URL would tell the page something about another origin.

Rejected: the specification's text, which no engine follows here and which leaks the URL.
